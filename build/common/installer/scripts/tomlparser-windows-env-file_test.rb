require "minitest/autorun"

# Verifies that every Windows environment-file writer keeps one NAME=value entry per line
# and ignores values that contain line breaks or NUL characters.
class WindowsEnvFileWriterTest < Minitest::Test
  SCRIPTS = %w[
    tomlparser.rb
    tomlparser-agent-config.rb
    tomlparser-common-agent-config.rb
    tomlparser-geneva-config.rb
    tomlparser-mdm-metrics-config.rb
    tomlparser-prom-customconfig.rb
  ].freeze

  module ConfigParseErrorLogger
    def self.logError(_message); end
  end

  def load_writer(script)
    source = File.read(File.join(__dir__, script))
    match = source.match(/^def get_command_windows\(.*?^end$/m)
    refute_nil match, "get_command_windows not found in #{script}"
    scope = Object.new
    scope.singleton_class.const_set(:ConfigParseErrorLogger, ConfigParseErrorLogger)
    scope.instance_eval(match[0])
    scope
  end

  def test_single_line_values_are_written_unchanged
    SCRIPTS.each do |script|
      assert_equal "SETTING=a=b,c\n", load_writer(script).get_command_windows("SETTING", "a=b,c"), script
      assert_equal "SETTING=true\n", load_writer(script).get_command_windows("SETTING", true), script
    end
  end

  def test_values_with_line_breaks_or_nul_are_ignored
    ["true\nOTHER=1", "true\r\nOTHER=1", "true\rOTHER=1", "true\u0000OTHER=1"].each do |value|
      SCRIPTS.each do |script|
        assert_equal "", load_writer(script).get_command_windows("SETTING", value), script
      end
    end
  end
end
