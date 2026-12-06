# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative 'test_helper'

# config.json defaults, overrides, invalid input and directory rules.
class ConfigTest < Minitest::Test
  Config = ArchitecturalMcp::Config

  def setup
    @dir = Dir.mktmpdir('archmcp-config')
    @env = { 'ARCHMCP_CONFIG_DIR' => @dir }
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def write_config(text)
    File.write(File.join(@dir, Config::CONFIG_FILE), text)
  end

  def test_missing_file_gives_defaults_without_error
    config = Config.load(env: @env)
    assert_equal [0, 30_000, false, 'info'],
                 [config.bridge_port, config.request_timeout_ms, config.eval_ruby_enabled, config.log_level]
    assert_nil config.error
  end

  def test_reads_overrides
    write_config(<<~JSON)
      {"bridge":{"port":5555,"request_timeout_ms":1000},
       "eval_ruby":{"enabled":true},"logging":{"level":"debug"}}
    JSON
    config = Config.load(env: @env)
    assert_equal [5555, 1000, true, 'debug'],
                 [config.bridge_port, config.request_timeout_ms, config.eval_ruby_enabled, config.log_level]
    assert_nil config.error
  end

  def test_unknown_keys_and_partial_sections_are_fine
    write_config('{"extra":1,"eval_ruby":{}}')
    config = Config.load(env: @env)
    refute config.eval_ruby_enabled
    assert_nil config.error
  end

  def test_invalid_json_gives_defaults_with_eval_disabled
    write_config('{"eval_ruby": {"enabled": true}')
    config = Config.load(env: @env)
    refute config.eval_ruby_enabled
    assert_match(/invalid JSON/, config.error)
  end

  def test_top_level_array_is_rejected
    write_config('[true]')
    config = Config.load(env: @env)
    refute config.eval_ruby_enabled
    assert_match(/top level/, config.error)
  end

  def test_a_wrong_type_disables_eval_even_when_eval_was_enabled
    write_config('{"eval_ruby":{"enabled":"true"}}')
    config = Config.load(env: @env)
    refute config.eval_ruby_enabled
    assert_match(/eval_ruby.enabled/, config.error)
  end

  def test_bool_is_not_accepted_as_a_port
    write_config('{"bridge":{"port":true}}')
    config = Config.load(env: @env)
    assert_equal 0, config.bridge_port
    assert_match(/bridge.port/, config.error)
  end

  def test_out_of_range_values_are_rejected
    write_config('{"bridge":{"port":70000}}')
    assert_match(/between 0 and 65535/, Config.load(env: @env).error)

    write_config('{"bridge":{"request_timeout_ms":0}}')
    assert_match(/at least 1/, Config.load(env: @env).error)

    write_config('{"logging":{"level":"trace"}}')
    config = Config.load(env: @env)
    assert_match(/logging.level/, config.error)
    refute config.eval_ruby_enabled
  end

  def test_a_section_that_is_not_an_object_is_rejected
    write_config('{"bridge":[]}')
    assert_match(/'bridge' must be a JSON object/, Config.load(env: @env).error)
  end

  def test_empty_override_falls_back_to_appdata
    env = { 'ARCHMCP_CONFIG_DIR' => '', 'APPDATA' => '/roaming' }
    assert_equal '/roaming/ArchitecturalMCP', Config.config_dir(env: env)
  end

  def test_directories_follow_the_spec
    env = { 'APPDATA' => 'C:/Users/u/AppData/Roaming', 'LOCALAPPDATA' => 'C:/Users/u/AppData/Local' }
    assert_equal File.join('C:/Users/u/AppData/Roaming', 'ArchitecturalMCP'), Config.config_dir(env: env)
    assert_equal File.join('C:/Users/u/AppData/Local', 'ArchitecturalMCP'), Config.runtime_dir(env: env)
    assert_equal File.join('C:/Users/u/AppData/Local', 'ArchitecturalMCP', 'bridge.json'),
                 Config.runtime_file_path(env: env)
  end

  def test_override_applies_to_both_directories
    assert_equal @dir, Config.config_dir(env: @env)
    assert_equal File.join(@dir, 'bridge.json'), Config.runtime_file_path(env: @env)
  end

  def test_no_directory_gives_defaults
    config = Config.load(env: {})
    refute config.eval_ruby_enabled
    assert_nil Config.runtime_file_path(env: {})
  end
end
