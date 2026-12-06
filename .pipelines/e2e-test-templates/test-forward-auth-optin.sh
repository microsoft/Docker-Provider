#!/usr/bin/env bash
# Enables the multi-tenancy forward shared-key opt-in on the current cluster, checks that
# sender and receiver authenticate and logs flow, then restores the configmap and secret.
set -euo pipefail

NS=kube-system
CM=container-azm-ms-agentconfig
SECRET=ama-logs-adx-secret
TENANT=mt-auth-test
WORK=$(mktemp -d)
K="kubectl -n $NS"

$K rollout status ds/ama-logs --timeout=10m
$K rollout status deploy/ama-logs-multitenancy --timeout=10m

$K get cm $CM -o json | jq -j '.data["log-data-collection-settings"]' > "$WORK/logs.toml"
$K get cm $CM -o json | jq -j '.data["agent-settings"] // ""' > "$WORK/agent.toml"
SECRET_EXISTED=false
if $K get secret $SECRET >/dev/null 2>&1; then
  SECRET_EXISTED=true
  if $K get secret $SECRET -o json | jq -e '.data.FORWARDSHAREDKEY' >/dev/null; then
    echo "##vso[task.logissue type=error]$SECRET already has FORWARDSHAREDKEY; refusing to overwrite"; exit 1
  fi
fi

restore() {
  rc=$?
  set +e
  echo "Restoring configmap, secret and test namespace"
  jq -n --rawfile l "$WORK/logs.toml" --rawfile a "$WORK/agent.toml" \
    '{data: {"log-data-collection-settings": $l, "agent-settings": $a}}' > "$WORK/restore.json"
  $K patch cm $CM --type merge --patch-file "$WORK/restore.json"
  if [ "$SECRET_EXISTED" = true ]; then
    $K patch secret $SECRET --type json -p '[{"op":"remove","path":"/data/FORWARDSHAREDKEY"}]'
  else
    $K delete secret $SECRET --ignore-not-found
  fi
  kubectl delete ns $TENANT --ignore-not-found --wait=false
  $K rollout restart ds/ama-logs deploy/ama-logs-multitenancy
  $K rollout status ds/ama-logs --timeout=10m
  $K rollout status deploy/ama-logs-multitenancy --timeout=10m
  rm -rf "$WORK"
  exit $rc
}
trap restore EXIT

kubectl create ns $TENANT
kubectl run logger -n $TENANT --image=mcr.microsoft.com/cbl-mariner/busybox:2.0 --restart=Never \
  --overrides='{"spec":{"nodeSelector":{"kubernetes.io/os":"linux"}}}' \
  -- sh -c 'i=0; while true; do echo "mt-forward-auth-marker $i"; i=$((i+1)); sleep 1; done'

KEY=$(openssl rand -hex 32)
if [ "$SECRET_EXISTED" = true ]; then
  $K patch secret $SECRET --type merge -p "{\"data\":{\"FORWARDSHAREDKEY\":\"$(printf %s "$KEY" | base64 -w0)\"}}" >/dev/null
else
  $K create secret generic $SECRET --from-literal=FORWARDSHAREDKEY="$KEY" >/dev/null
fi
unset KEY

python3 - "$WORK" "$TENANT" <<'PY'
import re, sys, json, pathlib
work, tenant = pathlib.Path(sys.argv[1]), sys.argv[2]
logs = (work / "logs.toml").read_text()
m = re.search(r"^[ \t]*\[log_collection_settings\.multi_tenancy\][^\n]*\n((?:(?!\s*\[)[^\n]*\n?)*)", logs, re.M)
if not m:
    sys.exit("multi_tenancy section not found in log-data-collection-settings")
kept = "".join(l + "\n" for l in m.group(1).splitlines() if not re.match(r"\s*[A-Za-z_]+\s*=", l))
body = kept + f'enabled = true\nadvanced_mode_enabled = true\nnamespaces = ["{tenant}"]\nservice_shared_key_auth = true\n'
logs = logs[:m.start(1)] + body + logs[m.end(1):]
agent = (work / "agent.toml").read_text()
if re.search(r"^[ \t]*\[agent_settings\.fbit_config\]", agent, re.M):
    sys.exit("active [agent_settings.fbit_config] already present; not overriding it")
# Multi-tenancy requires high log scale mode (documented in the configmap template).
agent = re.sub(r"^[ \t]*\[agent_settings\.high_log_scale\][^\n]*\n(?:(?!\s*\[)[^\n]*\n?)*", "", agent, flags=re.M)
agent += '\n[agent_settings.high_log_scale]\nenabled = true\n\n[agent_settings.fbit_config]\nenable_internal_metrics = "true"\n'
(work / "patch.json").write_text(json.dumps({"data": {"log-data-collection-settings": logs, "agent-settings": agent}}))
PY
$K patch cm $CM --type merge --patch-file "$WORK/patch.json"

$K rollout restart ds/ama-logs deploy/ama-logs-multitenancy
$K rollout status ds/ama-logs --timeout=10m
$K rollout status deploy/ama-logs-multitenancy --timeout=10m
kubectl wait -n $TENANT pod/logger --for=condition=Ready --timeout=5m

NODE=$(kubectl get pod logger -n $TENANT -o jsonpath='{.spec.nodeName}')
# Skip pods still terminating from the restart.
LIVE='.items[] | select(.metadata.deletionTimestamp == null and .status.phase == "Running")'
SENDER=$($K get pods -o json | jq -r --arg n "$NODE" "$LIVE"' | select(.spec.nodeName==$n and any(.metadata.ownerReferences[]?; .kind=="DaemonSet" and .name=="ama-logs")) | .metadata.name')
RECEIVERS=$($K get pods -l rsName=ama-logs-multitenancy -o json | jq -r "$LIVE | .metadata.name")
echo "sender=$SENDER receivers=$(echo $RECEIVERS) node=$NODE"
[ -n "$SENDER" ] && [ -n "$RECEIVERS" ] || { echo "##vso[task.logissue type=error]Sender or receiver pod not found"; exit 1; }

CONF=/etc/opt/microsoft/docker-cimprov
$K exec "$SENDER" -c ama-logs -- grep -E '^[[:space:]]+Shared_Key' "$CONF/fluent-bit-azmon-logs_tenant_$TENANT.conf" >/dev/null \
  || { echo "##vso[task.logissue type=error]Sender tenant forward output has no active Shared_Key"; exit 1; }
for r in $RECEIVERS; do
  $K exec "$r" -c ama-logs -- grep -E '^[[:space:]]+Shared_Key' "$CONF/fluent-bit-azmon-logs-svc.conf" >/dev/null \
    || { echo "##vso[task.logissue type=error]Receiver $r forward input has no active Shared_Key"; exit 1; }
done
for p in "$SENDER" $RECEIVERS; do
  if $K logs "$p" -c ama-logs | grep -E 'refusing to start|shared key is not available'; then
    echo "##vso[task.logissue type=error]$p reported a shared-key startup error"; exit 1
  fi
done

metric() { # pod, metric, alias
  $K exec "$1" -c ama-logs -- curl -s -m 5 http://127.0.0.1:9102/metrics \
    | awk -v m="$2" -v a="name=\"$3\"" 'index($0, m"{") == 1 && index($0, a) { s += $NF } END { print s + 0 }'
}
ok=false
for i in $(seq 1 12); do
  sleep 30
  sent=$(metric "$SENDER" fluentbit_output_proc_records_total "azmon_tenant_${TENANT}_forward")
  recv=0; out=0
  for r in $RECEIVERS; do
    recv=$((recv + $(metric "$r" fluentbit_input_records_total input_ama-logs-service_forward | cut -d. -f1)))
    out=$((out + $(metric "$r" fluentbit_output_proc_records_total output_ama-logs-service_azmon | cut -d. -f1)))
  done
  echo "poll $i: sender forwarded=$sent receiver received=$recv receiver flushed=$out"
  if [ "${sent%.*}" -gt 0 ] && [ "${recv%.*}" -gt 0 ] && [ "${out%.*}" -gt 0 ]; then ok=true; break; fi
done

SVCLOG=/var/opt/microsoft/docker-cimprov/log/fluent-bit-azmon-svc.log
for r in $RECEIVERS; do
  echo "Receiver $r forward/auth log lines:"
  $K exec "$r" -c ama-logs -- sh -c "grep -iE 'forward|handshake|shared|auth' $SVCLOG | tail -20" || true
  if $K exec "$r" -c ama-logs -- grep -iqE 'handshake.*(fail|error)|shared.?key.*(mismatch|fail|invalid)' $SVCLOG; then
    echo "##vso[task.logissue type=error]Receiver $r logged a forward authentication failure"; exit 1
  fi
done
[ "$ok" = true ] || { echo "##vso[task.logissue type=error]Logs did not flow sender -> receiver -> output with shared-key auth enabled"; exit 1; }
echo "Forward shared-key opt-in passed: sender and receiver authenticated and logs flowed"
