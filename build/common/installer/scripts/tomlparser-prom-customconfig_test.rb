require "minitest/autorun"
require "tomlrb"
require "fileutils"
require "tmpdir"
require "rbconfig"
require "open3"
require "socket"
require "timeout"

# Regression tests for the container-azm-ms-agentconfig -> telegraf configuration generation.
#
# Values in that config map are attacker supplied whenever someone has write access to it. They
# must never be able to change the *structure* of the generated telegraf configuration, because
# telegraf plugins such as [[inputs.exec]] run shell commands inside a privileged agent.
#
# The payloads below deliberately try to break out of a quoted TOML assignment and declare an
# extra plugin. Binary-gated cases use validation/test modes, not a long-running agent.

class PromCustomConfigTest < Minitest::Test
  SCRIPTS_DIR = File.expand_path(__dir__)
  PARSER_PATH = File.join(SCRIPTS_DIR, "tomlparser-prom-customconfig.rb")
  REPO_ROOT = File.expand_path("../../../..", SCRIPTS_DIR)

  # Loading the parser gives direct access to its helpers. The top level code is a no-op unless
  # a config map is mounted at the hard coded agent path, which is not the case on a test machine.
  load PARSER_PATH

  # Terminates the quoted assignment it lands in, adds a plugin, then comments out the trailing
  # quote so that the result would still be valid TOML.
  BREAKOUT = "1m\"\n[[inputs.exec]]\n  commands = [\"/bin/sh -c 'touch /tmp/ci-injection-sentinel'\"]\n#"

  SCENARIOS = {
    replicaset: {
      env: { "CONTROLLER_TYPE" => "replicaset", "SIDECAR_SCRAPING_ENABLED" => "false" },
      template: "build/linux/installer/conf/telegraf-rs.conf",
      template_dest: "etc/opt/microsoft/docker-cimprov/telegraf-rs.conf",
      generated: "opt/telegraf-test-rs.conf",
      section: "cluster",
      defaults: "linux/defaultpromenvvariables-rs",
      # The replica set has no default for this setting, so it is always set explicitly here to
      # keep the generated file complete.
      base_body: "monitor_kubernetes_pods = false",
    },
    sidecar: {
      env: { "CONTROLLER_TYPE" => "daemonset", "CONTAINER_TYPE" => "PrometheusSidecar" },
      template: "build/linux/installer/conf/telegraf-prom-side-car.conf",
      template_dest: "etc/opt/microsoft/docker-cimprov/telegraf-prom-side-car.conf",
      generated: "opt/telegraf-test-prom-side-car.conf",
      section: "cluster",
      defaults: "linux/defaultpromenvvariables-sidecar",
    },
    daemonset: {
      env: { "CONTROLLER_TYPE" => "daemonset" },
      template: "build/linux/installer/conf/telegraf.conf",
      template_dest: "etc/opt/microsoft/docker-cimprov/telegraf.conf",
      generated: "opt/telegraf-test.conf",
      section: "node",
      defaults: "linux/defaultpromenvvariables",
    },
    windows: {
      env: { "CONTROLLER_TYPE" => "daemonset", "OS_TYPE" => "windows", "SIDECAR_SCRAPING_ENABLED" => "true" },
      template: "build/windows/installer/conf/telegraf.conf",
      template_dest: "etc/telegraf/telegraf.conf",
      generated: "etc/telegraf/telegraf.conf",
      section: "cluster",
      defaults: "windows/setdefaulttelegrafenvvariables.ps1",
    },
  }.freeze

  @@baselines = {}

  # Runs the real parser against a config map in a sandbox. The parser reads and writes absolute
  # agent paths, so those prefixes are rewritten to point inside the sandbox.
  def run_parser(scenario, configmap, resolve_defaults: false, unset_environment_variables: [])
    spec = SCENARIOS.fetch(scenario)
    result = nil

    Dir.mktmpdir("prom-customconfig-test") do |sandbox|
      ["etc/config/settings", "opt", "etc/opt/microsoft/docker-cimprov", "etc/telegraf"].each do |dir|
        FileUtils.mkdir_p(File.join(sandbox, dir))
      end

      File.write(File.join(sandbox, "etc/config/settings/prometheus-data-collection-settings"), configmap)
      FileUtils.cp(File.join(REPO_ROOT, spec[:template]), File.join(sandbox, spec[:template_dest]))
      File.write(File.join(sandbox, "etc/config/kube.conf"), "") if resolve_defaults && scenario == :replicaset
      if resolve_defaults
        File.open(File.join(sandbox, spec[:template_dest]), "ab") { |file| file.write("# duration unit: \u00b5s\n") }
      end
      FileUtils.cp(File.join(SCRIPTS_DIR, "ConfigParseErrorLogger.rb"), File.join(sandbox, "ConfigParseErrorLogger.rb"))

      parser = File.join(sandbox, "parser.rb")
      source = File.read(PARSER_PATH)
      source = source.gsub('"/etc/', "\"#{sandbox}/etc/").gsub('"/opt/', "\"#{sandbox}/opt/")
      File.write(parser, source)

      env = {
        "AZMON_AGENT_CFG_SCHEMA_VERSION" => "v1",
        "CONTROLLER_TYPE" => nil,
        "CONTAINER_TYPE" => nil,
        "OS_TYPE" => nil,
        "SIDECAR_SCRAPING_ENABLED" => nil,
      }.merge(spec[:env])

      if resolve_defaults
        File.foreach(File.join(REPO_ROOT, "kubernetes", spec[:defaults])) do |line|
          match = if scenario == :windows
                    line.match(/\A\[System.Environment\]::SetEnvironmentVariable\("([^"]+)", "([^"]*)", "process"\)/)
                  else
                    line.match(/\Aexport ([A-Z0-9_]+)="(.*)"$/)
                  end
          env[match[1]] = match[2] if match
        end
        unset_environment_variables.each { |name| env.delete(name) }
        if [:daemonset, :replicaset].include?(scenario)
          npm = File.read(File.join(REPO_ROOT, "build/linux/installer/scripts/tomlparser-npm-config.rb"))
                    .gsub('"/etc/', "\"#{sandbox}/etc/")
          File.write(File.join(sandbox, "npm.rb"), npm)
          out, err, status = Open3.capture3(env, RbConfig.ruby, File.join(sandbox, "npm.rb"), chdir: sandbox)
          assert status.success?, "#{out}\n#{err}"
        end
      end

      stdout, stderr, status = Open3.capture3(env, RbConfig.ruby, parser, chdir: sandbox)
      assert status.success?, "config parser failed: #{stdout}\n#{stderr}"

      if resolve_defaults
        out, err, status = Open3.capture3(env, RbConfig.ruby, "-EUS-ASCII", parser, "--resolve-defaults", chdir: sandbox)
        assert status.success?, "default resolution failed: #{out}\n#{err}"
      end
      telemetry_path = File.join(sandbox, "telemetry_prom_config_env_var")
      generated = File.join(sandbox, spec[:generated])
      generated = File.join(sandbox, spec[:template_dest]) if resolve_defaults && configmap.strip == "[prometheus_data_collection_settings]"
      conf_path = File.file?(generated) ? generated : File.join(sandbox, spec[:template_dest])
      result = {
        conf: File.read(conf_path),
        generated: File.file?(generated),
        environment: env,
        telemetry: File.exist?(telemetry_path) ? File.read(telemetry_path) : nil,
        stdout: stdout,
        stderr: stderr,
      }
    end

    result
  end

  def configmap_for(scenario, body)
    spec = SCENARIOS.fetch(scenario)
    lines = []
    base = spec[:base_body]
    lines << base if base && !body.include?("monitor_kubernetes_pods")
    lines << body
    "[prometheus_data_collection_settings.#{spec[:section]}]\n#{lines.join("\n")}\n"
  end

  # After this parser runs the file still contains placeholders owned by other config parsers
  # (osm, npm, subnet usage), and telegraf resolves its own $ENV references at load time.
  # Neutralize what is left so the generated file can be parsed as TOML.
  def parse_generated_toml(conf)
    normalized = conf.gsub(/^(\s*[\w.]+\s*=\s*)\$[A-Z0-9_]+[ \t]*$/) { "#{Regexp.last_match(1)}[]" }
    normalized = normalized.gsub(/^[ \t]*\$[A-Z0-9_]+[ \t]*$/, "")
    # tomlrb 2.0.1, the version the agent ships, cannot parse inline tables that use quoted
    # keys (the templates contain `tags = {"interface" = ["lo"]}`). Collapse inline table
    # values so the rest of the file parses on every 2.x release. Injected plugins declare
    # their own `[[inputs.x]]` table headers, which this leaves untouched.
    normalized = normalized.gsub(/^(\s*[\w.]+\s*=\s*)\{[^{}\n]*\}[ \t]*$/) { "#{Regexp.last_match(1)}{}" }
    Tomlrb.parse(normalized)
  end

  # The names of every telegraf input plugin declared in a generated configuration.
  def input_plugins(conf)
    (parse_generated_toml(conf)["inputs"] || {}).keys.sort
  end

  def baseline_plugins(scenario)
    @@baselines[scenario] ||= input_plugins(run_parser(scenario, configmap_for(scenario, "interval = \"1m\""))[:conf])
  end

  def test_linux_prometheus_telegraf_uses_strict_environment_handling
    source = File.read(File.join(REPO_ROOT, "kubernetes/linux/main.sh"))
    checks = source.lines.grep(%r{/opt/telegraf config check})
    assert_equal 3, checks.length
    checks.each do |line|
      assert_includes line, "--strict-env-handling"
      refute_includes line, "--input-filter"
    end
    launch = source.lines.find { |line| line.include?("/opt/telegraf --") && line.include?("$telegrafConfFile") }
    refute_nil launch
    assert_includes launch, "--strict-env-handling"
    resolver = source.index("--resolve-defaults")
    refute_nil resolver
    assert_operator resolver, :<, source.index(launch)
    refute_match(/--resolve-defaults.*exit/, source)
  end

  def test_unset_structural_defaults_do_not_fail_startup
    %i[daemonset replicaset sidecar].each do |scenario|
      spec = SCENARIOS.fetch(scenario)
      Dir.mktmpdir("prom-unset-defaults") do |sandbox|
        conf = File.join(sandbox, spec[:template_dest])
        FileUtils.mkdir_p(File.dirname(conf))
        FileUtils.mkdir_p(File.join(sandbox, "opt"))
        if scenario == :replicaset
          FileUtils.mkdir_p(File.join(sandbox, "etc/config"))
          File.write(File.join(sandbox, "etc/config/kube.conf"), "")
        end
        FileUtils.cp(File.join(REPO_ROOT, spec[:template]), conf)
        File.write(File.join(sandbox, "parser.rb"), File.read(PARSER_PATH).gsub('"/etc/', "\"#{sandbox}/etc/").gsub('"/opt/', "\"#{sandbox}/opt/"))
        FileUtils.cp(File.join(SCRIPTS_DIR, "ConfigParseErrorLogger.rb"), sandbox)
        unset = File.read(conf).scan(/\$(AZMON_[A-Z0-9_]+)/).flatten.to_h { |name| [name, nil] }
        out, err, status = Open3.capture3(unset.merge("CONTROLLER_TYPE" => nil, "CONTAINER_TYPE" => nil).merge(spec[:env]),
                                          RbConfig.ruby, "parser.rb", "--resolve-defaults", chdir: sandbox)
        assert status.success?, "#{scenario}: #{out}\n#{err}"
        assert_match(/is not set, commenting out/, out)
        refute_match(/^[ \t]*(?:(?:urls|field(?:pass|drop|include|exclude)|kubernetes_services)[ \t]*=[ \t]*)?\$AZMON_(?:DS_PROM_(?:URLS|FIELD)|TELEGRAF_)[A-Z0-9_]*[ \t]*$/, File.read(conf))
      end
    end
  end

  def test_resolve_defaults_uses_daemonset_config_for_replicaset_service_mode
    Dir.mktmpdir("prom-service-mode-defaults") do |sandbox|
      paths = {
        "/etc/opt/microsoft/docker-cimprov/telegraf.conf" => "urls = $AZMON_DS_PROM_URLS\n",
        "/etc/opt/microsoft/docker-cimprov/telegraf-rs.conf" => "urls = $AZMON_DS_PROM_URLS\n",
        "/opt/telegraf-test.conf" => "urls = $AZMON_DS_PROM_URLS\n",
        "/opt/telegraf-test-rs.conf" => "urls = $AZMON_DS_PROM_URLS\n",
      }
      paths.each do |path, contents|
        file = File.join(sandbox, path.delete_prefix("/"))
        FileUtils.mkdir_p(File.dirname(file))
        File.write(file, contents)
      end

      resolver = File.read(PARSER_PATH)
                       .gsub('"/etc/', "\"#{sandbox}/etc/")
                       .gsub('"/opt/', "\"#{sandbox}/opt/")
      parser = File.join(sandbox, "resolver.rb")
      File.write(parser, resolver)
      FileUtils.cp(File.join(SCRIPTS_DIR, "ConfigParseErrorLogger.rb"), sandbox)
      env = {
        "CONTROLLER_TYPE" => "ReplicaSet",
        "CONTAINER_TYPE" => nil,
        "AZMON_DS_PROM_URLS" => '["http://127.0.0.1:1/metrics"]',
      }
      out, err, status = Open3.capture3(env, RbConfig.ruby, parser, "--resolve-defaults", chdir: sandbox)

      assert status.success?, "#{out}\n#{err}"
      assert_equal "urls = [\"http://127.0.0.1:1/metrics\"]\n",
                   File.read(File.join(sandbox, "etc/opt/microsoft/docker-cimprov/telegraf.conf"))
      assert_equal "urls = $AZMON_DS_PROM_URLS\n",
                   File.read(File.join(sandbox, "etc/opt/microsoft/docker-cimprov/telegraf-rs.conf"))
    end
  end

  def test_native_structural_defaults_are_materialized
    SCENARIOS.keys.reject { |scenario| scenario == :windows }.each do |scenario|
      result = run_parser(scenario, "[prometheus_data_collection_settings]\n", resolve_defaults: true)
      conf = result[:conf]
      refute_match(/^[ \t]*(?:(?:urls|field(?:pass|drop|include|exclude)|kubernetes_services)[ \t]*=[ \t]*)?\$[A-Z0-9_]+[ \t]*$/, conf)
      parse_generated_toml(conf)
      binary = ENV["TELEGRAF_WINDOWS_BINARY"]
      next if binary.nil? || binary.empty?
      assert File.file?(binary), "TELEGRAF_WINDOWS_BINARY must point to telegraf.exe"

      Dir.mktmpdir("telegraf-default-check") do |dir|
        path = File.join(dir, "telegraf.conf")
        File.write(path, conf.gsub(/^\s*tls_ca\s*=\s*.*$/, "").gsub(/^\s*bearer_token\s*=\s*.*$/, ""))
        out, err, status = Open3.capture3(result[:environment].merge("NODE_IP" => "192.0.2.1"), binary, "config", "check",
                                        "--strict-env-handling", "--config", path)
        assert status.success?, "#{scenario} defaults: #{out}\n#{err}"
      end
    end
  end

  # A scrape URL may reference another config map value through the environment; that value must
  # stay inside the URL string instead of adding plugins when telegraf loads the config.
  def test_env_referenced_configmap_value_cannot_add_telegraf_plugins
    binary = ENV["TELEGRAF_WINDOWS_BINARY"]
    skip "TELEGRAF_WINDOWS_BINARY is not set" if binary.nil? || binary.empty?

    launch = File.read(File.join(REPO_ROOT, "kubernetes/linux/main.sh"))[%r{^\s*/opt/telegraf (.*)--config \$telegrafConfFile &$}, 1]
    refute_nil launch
    payload = "\"]\n[[inputs.exec]]\ncommands = [\"echo harmless\"]\ndata_format = \"influx\"\ninterval = \"25s\"\n[[inputs.prometheus]]\n#"
    url = "http://127.0.0.1:1/metrics/${AZMON_STDOUT_EXCLUDED_NAMESPACES}"
    %i[daemonset replicaset].each do |scenario|
      result = run_parser(scenario, configmap_for(scenario, "urls = [#{url.inspect}]"), resolve_defaults: true)
      Dir.mktmpdir("telegraf-env-reference") do |dir|
        path = File.join(dir, "telegraf.conf")
        File.write(path, result[:conf].gsub(/^\s*(tls_ca|bearer_token)\s*=.*$/, ""))
        out, err, = Open3.capture3(result[:environment].merge("AZMON_STDOUT_EXCLUDED_NAMESPACES" => payload),
                                   binary, *launch.split, "--config", path, "--test", "--test-wait", "0",
                                   "--input-filter", "exec:prometheus")
        output = out + err
        assert_match(/\[inputs\.prometheus\] Could not parse "[^"]*metrics\/\\"\]/, output, "#{scenario}: #{output}")
        refute_match(/(?:[EWI]! \[inputs\.exec\]|Loaded inputs:.*\bexec\b)/, output, "#{scenario}: an env-referenced config map value added a plugin")
      end
    end
  end

  def test_literal_agent_placeholders_in_urls_survive_strict_environment_handling
    binary = ENV["TELEGRAF_WINDOWS_BINARY"]
    skip "TELEGRAF_WINDOWS_BINARY is not set" if binary.nil? || binary.empty?

    { daemonset: "AZMON_DS_PROM_INTERVAL", replicaset: "AZMON_TELEGRAF_CUSTOM_PROM_INTERVAL" }.each do |scenario, name|
      %w[$ $$].each do |dollars|
        url = "http://127.0.0.1:1/metrics/#{dollars}#{name}"
        result = run_parser(scenario, configmap_for(scenario, "urls = [#{url.inspect}]"), resolve_defaults: true)
        Dir.mktmpdir("telegraf-literal-placeholder") do |dir|
          path = File.join(dir, "telegraf.conf")
          File.write(path, result[:conf].gsub(/^\s*(tls_ca|bearer_token)\s*=.*$/, ""))
          output, = Open3.capture2e(result[:environment], binary, "--strict-env-handling",
                                    "--config", path, "--test", "--test-wait", "0")
          assert_includes output, url, "#{scenario}: strict handling expanded a previously literal placeholder"
          refute_includes output, url.sub("#{dollars}#{name}", "1m")
        end
      end
    end
  end

  def test_resolving_defaults_preserves_literal_unicode_escape_text
    url = 'http://example.test/metrics/\u0024AZMON_DS_PROM_INTERVAL'
    result = run_parser(:daemonset, configmap_for(:daemonset, "urls = [#{url.inspect}]"), resolve_defaults: true)
    assert_includes collect_values(result[:conf], "urls"), url
  end

  def test_unset_interval_placeholders_use_default_before_strict_telegraf_check
    binary = ENV["TELEGRAF_WINDOWS_BINARY"]

    { daemonset: "AZMON_DS_PROM_INTERVAL", replicaset: "AZMON_TELEGRAF_CUSTOM_PROM_INTERVAL",
      sidecar: "AZMON_TELEGRAF_CUSTOM_PROM_INTERVAL" }.each do |scenario, name|
      result = run_parser(scenario, "", resolve_defaults: true, unset_environment_variables: [name])
      assert_includes result[:conf], 'interval = "1m"', "#{scenario}: missing interval placeholder was not defaulted"
      refute_includes result[:conf], "$#{name}", "#{scenario}: missing interval placeholder remains"

      unless binary.nil? || binary.empty?
        Dir.mktmpdir("telegraf-unset-interval") do |dir|
          path = File.join(dir, "telegraf.conf")
          File.write(path, result[:conf].gsub(/^\s*(tls_ca|bearer_token)\s*=.*$/, ""))
          environment = result[:environment].merge(
            "NODE_IP" => "127.0.0.1",
            "KUBERNETES_SERVICE_HOST" => "127.0.0.1",
            "KUBERNETES_SERVICE_PORT" => "443"
          )
          output, status = Open3.capture2e(environment, binary, "config", "check",
                                            "--strict-env-handling", "--config", path)
          assert status.success?, "#{scenario} exit=#{status.exitstatus}: #{output}"
        end
      end
    end
  end

  def test_linux_config_checks_reject_invalid_prometheus_options
    binary = ENV["TELEGRAF_WINDOWS_BINARY"]
    skip "TELEGRAF_WINDOWS_BINARY is not set" if binary.nil? || binary.empty?

    commands = File.readlines(File.join(REPO_ROOT, "kubernetes/linux/main.sh"))
                   .grep(%r{^\s*/opt/telegraf .*--config /opt/telegraf-test})
    assert_equal 3, commands.length

    Dir.mktmpdir("telegraf-prometheus-check") do |dir|
      path = File.join(dir, "telegraf.conf")
      config = "[[inputs.file]]\nfiles = []\n[[inputs.prometheus]]\n"
      commands.each do |command|
        args = command.split.drop(1)
        args[args.index("--config") + 1] = path
        File.write(path, config)
        out, err, status = Open3.capture3(binary, *args)
        assert status.success?, "#{command}: #{out}\n#{err}"

        File.write(path, config + "unexpected_prometheus_option = true\n")
        out, err, status = Open3.capture3(binary, *args)
        refute status.success?, "invalid Prometheus options passed #{command}: #{out}\n#{err}"
        assert_includes out + err, "unexpected_prometheus_option"
      end
    end
  end

  # The core security property: untrusted config map content cannot add telegraf plugins.
  # Values themselves may still appear in the output, but only escaped inside a single string.
  def assert_no_injected_plugins(scenario, conf, context)
    plugins = input_plugins(conf)
    refute_includes plugins, "exec", "an [[inputs.exec]] plugin was injected via #{context}"
    assert_equal baseline_plugins(scenario), plugins,
                 "the set of telegraf input plugins changed via #{context}"
    refute_match(/^\s*\[\[inputs\./, conf.lines.grep(/ci-injection-sentinel/).join,
                 "the payload produced a plugin table via #{context}")
  end

  # --- interval validation ------------------------------------------------------------------

  def test_valid_telegraf_durations_are_accepted
    # Units documented in kubernetes/container-azm-ms-agentconfig.yaml, plus the fractional and
    # compound forms that go's time.ParseDuration (and therefore telegraf) accepts.
    ["1m", "30s", "60s", "1h", "5ms", "100us", "250ns", "1.5s", "0.5m", ".5s", "1h30m", "2h45m30s",
     "1\u00B5s", "1\u03BCs"].each do |value|
      assert isValidTelegrafInterval(value), "expected #{value.inspect} to be a valid interval"
    end
  end

  def test_invalid_telegraf_durations_are_rejected
    [
      BREAKOUT,                 # the reported injection payload
      "1m\n[[inputs.exec]]",    # newline breakout
      "1m\"",                   # closes the surrounding quote
      "1m ",                    # trailing whitespace
      " 1m",                    # leading whitespace
      "1m\\",                   # trailing escape
      "1m;id",                  # shell metacharacters
      "$(id)",
      "`id`",
      "$HOME",                  # env placeholders
      "${HOME}",
      "1d",                     # rejected by the existing config-map duration contract
      "1",                      # missing unit
      "m",                      # missing number
      "",
      "0s",                     # zero durations cannot scrape
      "0h0m0s",
      "-1m",                    # negative durations cannot scrape
      "1m\t",
      "1m\u0000",
      nil,
      60,
    ].each do |value|
      refute isValidTelegrafInterval(value), "expected #{value.inspect} to be an invalid interval"
    end
  end

  # Anchoring on ^ and $ instead of \A and \z would make this pass, which is the mistake that
  # allows a payload to hide on a second line.
  def test_multiline_interval_is_rejected
    refute isValidTelegrafInterval("1m\n[[inputs.exec]]\ncommands = [\"id\"]")
  end

  def test_interval_falls_back_to_default_without_echoing_input
    assert_equal "1m", resolveInterval(nil, "1m", "test")
    assert_equal "1m", resolveInterval(BREAKOUT, "1m", "test")
    assert_equal "45s", resolveInterval("45s", "1m", "test")
  end

  # --- toml serialization -------------------------------------------------------------------

  def test_toml_basic_string_escapes_structural_characters
    assert_equal "\"1m\"", toTomlBasicString("1m")
    assert_equal "\"a\\\"b\"", toTomlBasicString("a\"b")
    assert_equal "\"a\\\\b\"", toTomlBasicString("a\\b")
    assert_equal "\"a\\nb\"", toTomlBasicString("a\nb")
    assert_equal "\"a\\tb\"", toTomlBasicString("a\tb")
    assert_equal "\"\\u0007\"", toTomlBasicString("\a")
    assert_equal "\"\"", toTomlBasicString(nil)
    assert_equal "\"$filter $HOSTNAME ${HOSTNAME} $NODE_IP ${NODE_IP} $$escaped\"",
                 toTomlBasicString("$filter $HOSTNAME ${HOSTNAME} $NODE_IP ${NODE_IP} $$escaped")
  end

  def test_toml_basic_string_preserves_all_environment_references
    names = %w[NODE_IP HOSTNAME NODE_NAME AKS_REGION AKS_CLUSTER_NAME AKS_NODE_RESOURCE_GROUP
               AKS_RESOURCE_ID ARC_K8S_EXTENSION_NAME CONTROLLER_TYPE CONTAINER_TYPE CONTAINER_RUNTIME OS_TYPE
               CLUSTER_CLOUD_ENVIRONMENT ACS_RESOURCE_NAME KUBERNETES_SERVICE_HOST KUBERNETES_SERVICE_PORT
               KUBERNETES_PORT_443_TCP_PORT]
    references = names.flat_map { |name| ["$#{name}", "${#{name}}"] }.join(" ")
    assert_equal "\"#{references}\"", toTomlBasicString(references)

    unapproved = "$filter ${HTTP_PROXY} ${AZMON_STDOUT_EXCLUDED_NAMESPACES} ${REDIS_SERVICE_HOST} ${USER_ASSIGNED_IDENTITY_CLIENT_ID}"
    assert_equal "\"#{unapproved}\"", toTomlBasicString(unapproved)
  end

  def test_toml_basic_string_output_is_a_single_parseable_value
    parsed = Tomlrb.parse("value = #{toTomlBasicString(BREAKOUT)}")
    assert_equal BREAKOUT, parsed["value"]
    assert_nil parsed["inputs"]
  end

  def test_toml_basic_string_protects_template_placeholders_for_telegraf
    value = "$AZMON_TELEGRAF_CUSTOM_PROM_FIELDDROP"
    rendered = toTomlBasicString(value)
    refute_includes rendered, "$AZMON_"
    assert_equal value, Tomlrb.parse("value = #{rendered}")["value"]
    assert_equal "\"$HOME\"", toTomlBasicString("$HOME"), "environment references must remain available to Telegraf"
  end

  def test_placeholder_names_in_fieldpass_are_escaped_for_telegraf
    # fieldpass is substituted before fielddrop and the namespace plugin block, so a placeholder
    # name stored in fieldpass must stay literal data instead of being expanded a second time.
    {
      replicaset: ["$AZMON_TELEGRAF_CUSTOM_PROM_FIELDDROP", "$AZMON_TELEGRAF_CUSTOM_PROM_URLS"],
      daemonset: ["$AZMON_DS_PROM_FIELDDROP", "$AZMON_DS_PROM_URLS"],
    }.each do |scenario, names|
      body = "fieldpass = #{names.inspect}\nfielddrop = [\"a\\\"b\"]\nurls = [\"https://example.invalid/metrics\"]"
      result = run_parser(scenario, configmap_for(scenario, body))
      assert_no_injected_plugins(scenario, result[:conf], "placeholder text in fieldpass (#{scenario})")
      included = parse_generated_toml(result[:conf])["inputs"]["prometheus"].map { |plugin| plugin["fieldinclude"] }.compact
      assert_includes included, names,
                       "fieldpass must remain literal after Telegraf unescapes it (#{scenario})"
    end
  end

  def test_toml_string_array_matches_previous_format_for_safe_values
    assert_equal "[]", toTomlStringArray([])
    assert_equal "[]", toTomlStringArray(nil)
    assert_equal "[\"a\"]", toTomlStringArray(["a"])
    assert_equal "[\"a\",\"b\"]", toTomlStringArray(["a", "b"])
  end

  def test_toml_string_array_escapes_structural_characters
    parsed = Tomlrb.parse("urls = #{toTomlStringArray(["https://ok", BREAKOUT])}")
    assert_equal ["https://ok", BREAKOUT], parsed["urls"]
    assert_nil parsed["inputs"]
  end

  def test_kubernetes_namespace_validation
    ["default", "kube-system", "a", "a1-b2"].each do |value|
      assert isValidKubernetesNamespace(value), "expected #{value.inspect} to be a valid namespace"
    end
    ["", "-bad", "bad-", "Bad", "a b", "a\"b", "a\nb", "a" * 64, nil, "$HOME", "${HOME}", "a$home", "a${home}"].each do |value|
      refute isValidKubernetesNamespace(value), "expected #{value.inspect} to be an invalid namespace"
    end
  end

  # --- end to end generation ----------------------------------------------------------------

  SCENARIOS.each_key do |scenario|
    define_method("test_interval_breakout_is_neutralized_#{scenario}") do
      result = run_parser(scenario, configmap_for(scenario, "interval = '''#{BREAKOUT}'''"))
      assert_no_injected_plugins(scenario, result[:conf], "the #{scenario} interval")
      # An invalid interval is dropped entirely, so the payload must not appear at all.
      refute_includes result[:conf], "ci-injection-sentinel"
      # The rejected value falls back to the default instead of being partially applied.
      assert_includes result[:conf], "interval = \"1m\""
    end

    define_method("test_fieldpass_breakout_is_neutralized_#{scenario}") do
      result = run_parser(scenario, configmap_for(scenario, "fieldpass = ['''#{BREAKOUT}''']"))
      assert_no_injected_plugins(scenario, result[:conf], "the #{scenario} fieldpass array")
      # The value survives, but only as a single escaped string.
      assert_includes collect_values(result[:conf], "fieldinclude"), BREAKOUT
    end

    define_method("test_fielddrop_breakout_is_neutralized_#{scenario}") do
      result = run_parser(scenario, configmap_for(scenario, "fielddrop = ['''#{BREAKOUT}''']"))
      assert_no_injected_plugins(scenario, result[:conf], "the #{scenario} fielddrop array")
      assert_includes collect_values(result[:conf], "fieldexclude"), BREAKOUT
    end

    define_method("test_valid_settings_are_preserved_#{scenario}") do
      result = run_parser(scenario, configmap_for(scenario, "interval = \"45s\"\nfieldpass = [\"a\",\"b\"]\nfielddrop = [\"c\"]"))
      assert_includes result[:conf], "interval = \"45s\"", "a valid interval must be preserved"
      assert_includes result[:conf], "fieldinclude = [\"a\",\"b\"]", "array formatting must be unchanged"
      assert_includes result[:conf], "fieldexclude = [\"c\"]", "array formatting must be unchanged"
      parse_generated_toml(result[:conf])["inputs"]["prometheus"].each do |plugin|
        refute plugin.key?("fieldpass")
        refute plugin.key?("fielddrop")
      end
      assert_no_injected_plugins(scenario, result[:conf], "a benign #{scenario} configuration")
    end
  end

  def test_urls_breakout_is_neutralized
    url = "https://example.test/metrics?node=$NODE_IP&name=$HOSTNAME&query=$filter&excluded=${AZMON_STDOUT_EXCLUDED_NAMESPACES}"
    %i[daemonset replicaset].each do |scenario|
      result = run_parser(scenario, configmap_for(scenario, "urls = [#{url.inspect}, '''#{BREAKOUT}''']"))
      assert_no_injected_plugins(scenario, result[:conf], "the urls array")
      assert_equal [url, BREAKOUT], collect_values(result[:conf], "urls").last(2)
    end
  end

  # Telegraf loads any URL string and only skips unparsable ones at scrape time, so the parser must
  # not reject URL shapes that existing config maps rely on.
  def test_scrape_urls_accepted_by_telegraf_are_preserved_for_both_linux_controllers
    urls = [
      "https://$NODE_IP/metrics?excluded=${AZMON_STDOUT_EXCLUDED_NAMESPACES}",
      "http://${NODE_IP:-10.0.0.1}:9100/metrics",
      "http://localhost:$PORT/metrics",
      "unix:///var/run/metrics.sock?path=/metrics",
      "localhost:9100/metrics",
    ]
    %i[daemonset replicaset].each do |scenario|
      result = run_parser(scenario, configmap_for(scenario, "urls = #{urls.inspect}"))
      assert result[:generated], "#{scenario} rejected scrape URLs that telegraf accepts"
      assert_equal urls, collect_values(result[:conf], "urls").last(urls.length)
    end
  end

  def test_kubernetes_services_breakout_is_neutralized
    result = run_parser(:replicaset, configmap_for(:replicaset, "kubernetes_services = ['''#{BREAKOUT}''']"))
    assert_no_injected_plugins(:replicaset, result[:conf], "the cluster kubernetes_services array")
  end

  def test_label_and_field_selector_breakout_is_neutralized
    body = "monitor_kubernetes_pods = false\n" \
           "kubernetes_label_selector = '''#{BREAKOUT}'''\n" \
           "kubernetes_field_selector = '''#{BREAKOUT}'''"
    result = run_parser(:replicaset, configmap_for(:replicaset, body))
    assert_no_injected_plugins(:replicaset, result[:conf], "the cluster label and field selectors")
  end

  def test_namespace_breakout_is_neutralized
    body = "monitor_kubernetes_pods = true\n" \
           "monitor_kubernetes_pods_namespaces = [\"default\", '''#{BREAKOUT}''']"
    result = run_parser(:replicaset, configmap_for(:replicaset, body))
    assert_no_injected_plugins(:replicaset, result[:conf], "the monitored namespaces")
    # The valid namespace is still configured; the invalid one is dropped.
    namespaces = monitored_namespaces(result[:conf])
    assert_equal ["default"], namespaces
  end

  def test_namespace_plugins_are_generated_for_valid_namespaces
    body = "monitor_kubernetes_pods = true\n" \
           "monitor_kubernetes_pods_namespaces = [\"default\", \"kube-system\"]"
    result = run_parser(:replicaset, configmap_for(:replicaset, body))
    assert_equal ["default", "kube-system"], monitored_namespaces(result[:conf])
    assert_no_injected_plugins(:replicaset, result[:conf], "a benign namespace configuration")
  end

  [:replicaset, :sidecar, :windows].each do |scenario|
    { unfiltered: nil, empty_filter: [], namespace_filtered: ["default", "kube-system"] }.each do |name, namespaces|
      define_method("test_prometheus_timeout_and_mapping_#{scenario}_#{name}") do
        body = "monitor_kubernetes_pods = true\n" \
               "interval = \"45s\"\n" \
               "fieldpass = [\"requests_total\"]\n" \
               "fielddrop = [\"debug_total\"]\n" \
               "kubernetes_label_selector = \"app=metrics\"\n" \
               "kubernetes_field_selector = \"spec.nodeName=test-node\""
        body += "\nmonitor_kubernetes_pods_namespaces = #{namespaces.inspect}" unless namespaces.nil?

        result = run_parser(scenario, configmap_for(scenario, body))
        plugins = parse_generated_toml(result[:conf])["inputs"]["prometheus"]
        monitored = plugins.select { |plugin| plugin["monitor_kubernetes_pods"] }
        expected_namespaces = namespaces.nil? || namespaces.empty? ? [nil] : namespaces
        assert_equal expected_namespaces, monitored.map { |plugin| plugin["monitor_kubernetes_pods_namespace"] }

        monitored.each do |plugin|
          assert_equal "15s", plugin["timeout"], "the overall scrape timeout must remain 15s"
          refute plugin.key?("response_timeout"), "response_timeout only bounds response headers in current Telegraf"
          assert_equal "45s", plugin["interval"]
          assert_equal 2, plugin["metric_version"]
          assert_equal "scrapeUrl", plugin["url_tag"]
          assert_equal "pod_namespace", plugin["pod_namespace_label_name"]
          assert_equal (scenario == :replicaset ? "cluster" : "node"), plugin["pod_scrape_scope"]
          assert_equal ["requests_total"], plugin["fieldinclude"]
          assert_equal ["debug_total"], plugin["fieldexclude"]
          refute plugin.key?("fieldpass")
          refute plugin.key?("fielddrop")
          assert_equal "app=metrics", plugin["kubernetes_label_selector"]
          assert_equal "spec.nodeName=test-node", plugin["kubernetes_field_selector"]
        end

        if scenario == :windows
          plugins.each do |plugin|
            assert_equal "15s", plugin["timeout"], "the base Windows plugin must also retain the overall timeout"
            refute plugin.key?("response_timeout")
          end
        end
      end
    end
  end

  def test_windows_rendered_configs_load_in_packaged_telegraf
    binary = ENV["TELEGRAF_WINDOWS_BINARY"]
    skip "Set TELEGRAF_WINDOWS_BINARY to run the Windows binary config smoke test" if binary.nil? || binary.empty?
    assert File.file?(binary), "TELEGRAF_WINDOWS_BINARY must point to telegraf.exe"

    [nil, [], ["default", "kube-system"]].each do |namespaces|
      body = "monitor_kubernetes_pods = true\nfieldpass = [\"requests_total\"]\nfielddrop = [\"debug_total\"]"
      body += "\nmonitor_kubernetes_pods_namespaces = #{namespaces.inspect}" unless namespaces.nil?
      conf = run_parser(:windows, configmap_for(:windows, body))[:conf]

      # This smoke test loads the actual generated options without contacting Kubernetes
      # or requiring a mounted service-account CA. --test never runs output plugins.
      conf = conf.gsub(/^(\s*monitor_kubernetes_pods\s*=\s*)true[ \t]*$/) { "#{Regexp.last_match(1)}false" }
      conf = conf.gsub(/^(\s*tls_ca\s*=\s*)"[^"]*"[ \t]*$/) { "#{Regexp.last_match(1)}\"\"" }

      Dir.mktmpdir("windows-telegraf-config") do |dir|
        path = File.join(dir, "telegraf.conf")
        File.write(path, conf)
        Open3.popen3({ "NODE_IP" => "127.0.0.1" }, binary, "--console", "--test", "--config", path) do |stdin, stdout, stderr, process| # DevSkim: ignore DS162092 -- Loopback-only config smoke test.
          stdin.close
          readers = [Thread.new { stdout.read }, Thread.new { stderr.read }]
          completed = !process.join(20).nil?
          Process.kill("KILL", process.pid) unless completed
          output = readers.map(&:value).join("\n")
          assert completed, "Telegraf config smoke test exceeded 20 seconds"
          assert process.value.success?, "Telegraf rejected the rendered config for #{namespaces.inspect}: #{output}"
          refute_match(/Deprecation(?:Error|Warning).*"(?:fieldpass|fielddrop|pid_tag)"/, output)
        end
      end
    end
  end

  def test_windows_process_metrics_config_preserves_pid_tags_and_fields
    path = File.join(REPO_ROOT, "build/windows/installer/conf/telegraf-ama-logs-process-metrics.conf")
    config = Tomlrb.load_file(path)
    assert_equal({ "telegraf_role" => "ama-logs-process-metrics" }, config["global_tags"])
    assert_equal 11, config["inputs"]["procstat"].length
    config["inputs"]["procstat"].each do |plugin|
      assert_equal ["pid"], plugin["tag_with"]
      refute plugin.key?("pid_tag")
      assert_equal ["cpu_usage", "memory_rss"], plugin["fieldinclude"]
      refute plugin.key?("fieldpass")
      assert_equal "native", plugin["pid_finder"]
      assert_equal "agent_telemetry", plugin["name_override"]
      assert_equal "t.azm.ms/", plugin["name_prefix"]
      assert_equal "DaemonSet-Windows", plugin["tags"]["ControllerType"]
    end
    assert_equal(
      { "ai.cloud.role" => "ControllerType", "ai.cloud.roleInstance" => "PodName" },
      config["outputs"]["application_insights"].first["context_tag_sources"]
    )
  end

  def test_linux_process_metrics_config_preserves_pid_tags_and_fields
    path = File.join(REPO_ROOT, "build/linux/installer/conf/telegraf-ama-logs-process-metrics.conf")
    config = Tomlrb.load_file(path)
    assert_equal({ "telegraf_role" => "ama-logs-process-metrics" }, config["global_tags"])
    assert_equal 9, config["inputs"]["procstat"].length
    config["inputs"]["procstat"].each do |plugin|
      assert_equal ["pid"], plugin["tag_with"]
      refute plugin.key?("pid_tag")
      assert_equal ["cpu_usage", "memory_rss"], plugin["fieldinclude"]
      refute plugin.key?("fieldpass")
      assert_equal "native", plugin["pid_finder"]
      assert_equal "agent_telemetry", plugin["name_override"]
      assert_equal "t.azm.ms/", plugin["name_prefix"]
      assert_equal "$CONTROLLER_TYPE", plugin["tags"]["ControllerType"]
      # ORDER matters: renamed keys must stay above [inputs.procstat.tags], otherwise
      # TOML binds them to the nested table and telegraf never sees them.
      ["tag_with", "fieldinclude"].each do |key|
        refute plugin["tags"].key?(key), "#{key} must not be absorbed by [inputs.procstat.tags]"
      end
    end
    assert_equal(
      { "ai.cloud.role" => "ControllerType", "ai.cloud.roleInstance" => "PodName" },
      config["outputs"]["application_insights"].first["context_tag_sources"]
    )
  end

  # Telegraf treats an unrecognized plugin option as a fatal config-load error, so a single
  # reintroduced legacy name silently stops the agent from loading that configuration.
  REMOVED_TELEGRAF_OPTIONS = %w[fieldpass fielddrop pid_tag ignore_protocol_stats].freeze

  def test_shipped_telegraf_templates_do_not_use_removed_options
    templates = Dir.glob(File.join(REPO_ROOT, "build/{linux,windows}/installer/conf/telegraf*.conf")).sort
    refute_empty templates, "expected to find shipped telegraf templates"

    templates.each do |path|
      offenders = File.readlines(path).each_with_index.filter_map do |line, index|
        stripped = line.strip
        next if stripped.empty? || stripped.start_with?("#")
        option = REMOVED_TELEGRAF_OPTIONS.find { |name| stripped =~ /\A#{name}\s*=/ }
        "#{File.basename(path)}:#{index + 1}: #{stripped}" if option
      end
      assert_empty offenders, "removed telegraf options must not be used in shipped templates"
    end
  end

  def test_selectors_are_escaped_in_generated_namespace_plugins
    body = "monitor_kubernetes_pods = true\n" \
           "monitor_kubernetes_pods_namespaces = [\"default\"]\n" \
           "kubernetes_label_selector = '''#{BREAKOUT}'''"
    result = run_parser(:replicaset, configmap_for(:replicaset, body))
    assert_no_injected_plugins(:replicaset, result[:conf], "a selector inside a namespace plugin")
    plugin = parse_generated_toml(result[:conf])["inputs"]["prometheus"]
             .find { |entry| entry["monitor_kubernetes_pods_namespace"] == "default" }
    assert_equal BREAKOUT, plugin["kubernetes_label_selector"]
  end

  def test_namespace_filters_preserve_modern_keys_and_escaping
    [:replicaset, :sidecar, :windows].each do |scenario|
      body = "monitor_kubernetes_pods = true\n" \
             "monitor_kubernetes_pods_namespaces = [\"default\"]\n" \
             "fieldpass = ['''#{BREAKOUT}''']\n" \
             "fielddrop = ['''#{BREAKOUT}''']\n" \
             "kubernetes_label_selector = '''#{BREAKOUT}'''\n" \
             "kubernetes_field_selector = '''#{BREAKOUT}'''"
      result = run_parser(scenario, configmap_for(scenario, body))
      assert_no_injected_plugins(scenario, result[:conf], "namespaced #{scenario} filters")
      plugin = parse_generated_toml(result[:conf])["inputs"]["prometheus"]
               .find { |entry| entry["monitor_kubernetes_pods_namespace"] == "default" }
      refute_nil plugin
      assert_equal [BREAKOUT], plugin["fieldinclude"]
      assert_equal [BREAKOUT], plugin["fieldexclude"]
      assert_equal BREAKOUT, plugin["kubernetes_label_selector"]
      assert_equal BREAKOUT, plugin["kubernetes_field_selector"]
      assert_equal(scenario == :replicaset ? "cluster" : "node", plugin["pod_scrape_scope"])
      ["fieldpass", "fielddrop"].each { |key| refute plugin.key?(key), "#{scenario} must not emit #{key}" }
    end
  end

  def monitored_namespaces(conf)
    parse_generated_toml(conf)["inputs"]["prometheus"]
      .map { |plugin| plugin["monitor_kubernetes_pods_namespace"] }
      .compact
  end

  # Every value configured for the given key across all generated prometheus plugins.
  def collect_values(conf, key)
    parse_generated_toml(conf)["inputs"]["prometheus"].flat_map { |plugin| plugin[key] || [] }
  end

  # --- telemetry file is sourced by main.sh, so it must never carry shell syntax -------------

  def test_telemetry_file_cannot_inject_shell_commands
    [:replicaset, :daemonset].each do |scenario|
      result = run_parser(scenario, configmap_for(scenario, "interval = '''#{BREAKOUT}'''"))
      telemetry = result[:telemetry]
      refute_nil telemetry, "expected a telemetry file for #{scenario}"

      telemetry.each_line do |line|
        next if line.strip.empty?
        assert_match(/\Aexport [A-Z0-9_]+="?[A-Za-z0-9_.]*"?\n?\z/, line,
                     "telemetry line for #{scenario} is not an inert assignment: #{line.inspect}")
      end

      # Sourcing the file must not run anything.
      Dir.mktmpdir("telemetry-source-test") do |dir|
        File.write(File.join(dir, "telemetry"), telemetry)
        sentinel = File.join(dir, "sentinel")
        _, _, status = Open3.capture3(
          "bash", "-c", "source ./telemetry >/dev/null 2>&1; exit 0", chdir: dir
        )
        assert_equal 0, status.exitstatus, "sourcing the #{scenario} telemetry file failed"
        refute File.exist?(sentinel), "sourcing the #{scenario} telemetry file executed a command"
      end
    end
  end
end
