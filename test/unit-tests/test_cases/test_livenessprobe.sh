#!/bin/bash

source "$(dirname "$0")/../test_framework.sh"

PROBE_SCRIPT="$(cd "$(dirname "$0")/../../.." && pwd)/build/linux/installer/scripts/livenessprobe.sh"
ORIGINAL_PATH="$PATH"

setup_probe() {
    setup
    mock_file "$TEST_DIR/env_vars" "CONTROLLER_TYPE=ReplicaSet"
    mock_file "$TEST_DIR/processes" "mdsd
fluent-bit
amacoreagent
fluentd supervisor
fluentd worker
telegraf"
    # shellcheck disable=SC2016
    mock_file "$TEST_DIR/bin/ps" '#!/bin/bash
cat "$TEST_DIR/processes"'
    mock_file "$TEST_DIR/bin/ruby" '#!/bin/bash
exit 0'
    chmod +x "$TEST_DIR/bin/ps" "$TEST_DIR/bin/ruby"
    mkdir -p "$TEST_DIR/configchunks"
    touch "$TEST_DIR/termination-log" "$TEST_DIR/container.stdout" "$TEST_DIR/write-to-traces"
    mock_file "$TEST_DIR/syslog.status" "disabled"
    mock_file "$TEST_DIR/dcr_env_var" "LOGS_AND_EVENTS_ONLY=false"

    # Redirect filesystem boundaries, but execute the production probe and its checks.
    sed \
        -e "s|/opt/env_vars|$TEST_DIR/env_vars|g" \
        -e "s|/opt/dcr-config-parser.rb|$TEST_DIR/dcr-config-parser.rb|g" \
        -e "s|/opt/dcr_env_var|$TEST_DIR/dcr_env_var|g" \
        -e "s|/var/opt/microsoft/docker-cimprov/state/syslog.status|$TEST_DIR/syslog.status|g" \
        -e "s|/etc/mdsd.d/config-cache/configchunks|$TEST_DIR/configchunks|g" \
        -e "s|/etc/opt/microsoft/docker-cimprov/70-rsyslog-forward-mdsd-ci.conf|$TEST_DIR/rsyslog.conf|g" \
        -e "s|/var/run/mdsd-ci|$TEST_DIR/mdsd-ci|g" \
        -e "s|/etc/config/kube.conf|$TEST_DIR/kube.conf|g" \
        -e "s|/dev/termination-log|$TEST_DIR/termination-log|g" \
        -e "s|/dev/write-to-traces|$TEST_DIR/write-to-traces|g" \
        -e "s|/proc/1/fd/1|$TEST_DIR/container.stdout|g" \
        "$PROBE_SCRIPT" > "$TEST_DIR/livenessprobe.sh"
    export PATH="$TEST_DIR/bin:$ORIGINAL_PATH"
}

run_probe() {
    (cd "$TEST_DIR" && bash ./livenessprobe.sh) > "$TEST_DIR/probe.stdout" 2> "$TEST_DIR/probe.stderr"
    PROBE_STATUS=$?
}

teardown_probe() {
    export PATH="$ORIGINAL_PATH"
    teardown
}

assert_failure_reason() {
    local reason="$1"
    local message="$2"
    local destination

    assert_equals 1 "$PROBE_STATUS" "($reason exit status)"
    assert_equals "$message" "$(cat "$TEST_DIR/termination-log")" "($reason termination message)"
    for destination in probe.stdout container.stdout; do
        grep -F "reason=$reason " "$TEST_DIR/$destination" | grep -Fq "message=$message"
        assert_equals 0 "$?" "($reason in $destination)"
    done
    grep -q "Liveness probe failed:" "$TEST_DIR/write-to-traces"
    assert_equals 1 "$?" "($reason no duplicate diagnostic in trace file)"
}

test_config_change_reason() {
    setup_probe
    mock_file "$TEST_DIR/inotifyoutput.txt" "CREATE"
    mock_file "$TEST_DIR/write-to-traces" "Existing diagnostic"
    run_probe
    assert_failure_reason config_changed "inotifyoutput.txt has been updated - config changed"
    assert_equals "Existing diagnostic" "$(cat "$TEST_DIR/write-to-traces")" "(existing trace content preserved)"
    teardown_probe
}

test_dcr_change_reason() {
    setup_probe
    mock_file "$TEST_DIR/env_vars" "CONTROLLER_TYPE=DaemonSet
LOGS_AND_EVENTS_ONLY=false"
    mock_file "$TEST_DIR/dcr_env_var" "LOGS_AND_EVENTS_ONLY=true"
    run_probe
    assert_failure_reason dcr_config_changed "dcr_env_var has been updated - dcr config changed"
    teardown_probe
}

test_osm_change_reason() {
    setup_probe
    mock_file "$TEST_DIR/env_vars" "CONTROLLER_TYPE=DaemonSet
CONTAINER_TYPE=PrometheusSidecar
LOGS_AND_EVENTS_ONLY=false"
    mock_file "$TEST_DIR/inotifyoutput-osm.txt" "CREATE"
    run_probe
    assert_failure_reason osm_config_changed "inotifyoutput-osm.txt has been updated - config changed"
    teardown_probe
}

test_missing_process_reasons() {
    local process pattern reason message
    for process in mdsd fluent-bit amacoreagent fluentd supervisor worker telegraf; do
        setup_probe
        mock_file "$TEST_DIR/env_vars" "CONTROLLER_TYPE=ReplicaSet
IS_HIGH_LOG_SCALE_MODE=true
AZMON_TELEGRAF_LIVENESSPROBE_ENABLED=true"
        pattern="$process"
        case "$process" in
            mdsd) reason=mdsd_not_running; message="mdsd is not running" ;;
            fluent-bit) reason=fluent_bit_not_running; message="Fluentbit is not running" ;;
            amacoreagent)
                reason=amacoreagent_not_running
                message="amacoreagent is not running when high log scale or OpenTelemetry logs is enabled"
                ;;
            fluentd) reason=fluentd_not_running; message="fluentd is not running" ;;
            supervisor) reason=fluentd_supervisor_not_running; message="fluentd supervisor is not running" ;;
            worker) reason=fluentd_worker_not_running; message="fluentd worker is not running" ;;
            telegraf)
                reason=telegraf_not_running
                message="Telegraf is not running (controller: ReplicaSet, container type: )"
                ;;
        esac
        grep -v "$pattern" "$TEST_DIR/processes" > "$TEST_DIR/remaining-processes"
        mv "$TEST_DIR/remaining-processes" "$TEST_DIR/processes"
        run_probe
        assert_failure_reason "$reason" "$message"
        if [[ "$process" == telegraf ]]; then
            assert_equals "$message" "$(cat "$TEST_DIR/write-to-traces")" "(enabled Telegraf retains its original trace warning)"
        fi
        teardown_probe
    done
}

test_healthy_and_disabled_checks() {
    local scenario
    for scenario in healthy muted_sidecar logs_and_events_only telegraf_disabled replicaset_telegraf_disabled; do
        setup_probe
        case "$scenario" in
            healthy) ;;
            muted_sidecar)
                mock_file "$TEST_DIR/env_vars" "CONTROLLER_TYPE=ReplicaSet
CONTAINER_TYPE=PrometheusSidecar
MUTE_PROM_SIDECAR=true"
                : > "$TEST_DIR/processes"
                ;;
            logs_and_events_only)
                mock_file "$TEST_DIR/env_vars" "CONTROLLER_TYPE=DaemonSet
LOGS_AND_EVENTS_ONLY=true"
                mock_file "$TEST_DIR/dcr_env_var" "LOGS_AND_EVENTS_ONLY=true"
                mock_file "$TEST_DIR/processes" "mdsd
fluent-bit"
                ;;
            telegraf_disabled)
                mock_file "$TEST_DIR/processes" "mdsd
fluent-bit
fluentd supervisor
fluentd worker"
                ;;
            replicaset_telegraf_disabled)
                mock_file "$TEST_DIR/env_vars" "CONTROLLER_TYPE=ReplicaSet
AZMON_TELEGRAF_LIVENESSPROBE_ENABLED=true
TELEMETRY_RS_TELEGRAF_DISABLED=true"
                mock_file "$TEST_DIR/processes" "mdsd
fluent-bit
fluentd supervisor
fluentd worker"
                ;;
        esac
        run_probe
        assert_equals 0 "$PROBE_STATUS" "($scenario stays healthy)"
        assert_equals "" "$(cat "$TEST_DIR/termination-log")" "($scenario no termination message)"
        assert_equals "" "$(cat "$TEST_DIR/container.stdout")" "($scenario no container diagnostic)"
        grep -q "Liveness probe failed:" "$TEST_DIR/probe.stdout" "$TEST_DIR/write-to-traces"
        assert_equals 1 "$?" "($scenario no failure diagnostic)"
        if [[ "$scenario" == telegraf_disabled ]]; then
            grep -q "Telegraf is not running" "$TEST_DIR/write-to-traces"
            assert_equals 0 "$?" "(disabled Telegraf retains its warning)"
        fi
        teardown_probe
    done
}

test_diagnostic_write_failure() {
    local destination remaining
    for destination in termination-log container.stdout; do
        setup_probe
        mock_file "$TEST_DIR/inotifyoutput.txt" "CREATE"
        mv "$TEST_DIR/$destination" "$TEST_DIR/original-log"
        mkdir "$TEST_DIR/$destination"
        run_probe
        assert_equals 1 "$PROBE_STATUS" "(unwritable $destination still fails the probe)"
        test -s "$TEST_DIR/probe.stderr"
        assert_equals 0 "$?" "(unwritable $destination reports the write error)"
        for remaining in probe.stdout container.stdout; do
            if [[ "$remaining" != "$destination" ]]; then
                grep -q "reason=config_changed" "$TEST_DIR/$remaining"
                assert_equals 0 "$?" "(unwritable $destination does not prevent $remaining)"
            fi
        done
        teardown_probe
    done
}

run_all_tests() {
    test_config_change_reason
    test_dcr_change_reason
    test_osm_change_reason
    test_missing_process_reasons
    test_healthy_and_disabled_checks
    test_diagnostic_write_failure
    print_test_summary
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    run_all_tests
fi
