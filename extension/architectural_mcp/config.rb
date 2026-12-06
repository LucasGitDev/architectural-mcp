# frozen_string_literal: true

require 'json'

module ArchitecturalMcp
  # Local configuration (docs/architecture/bridge-protocol.md, section 11).
  #
  # A missing file gives the defaults. An unreadable, malformed or mistyped file also gives the
  # defaults, with `error` describing the problem and eval.ruby disabled. The extension must
  # never enable eval because of a broken file.
  class Config
    OVERRIDE_ENV = 'ARCHMCP_CONFIG_DIR'
    APP_DIR_NAME = 'ArchitecturalMCP'
    CONFIG_FILE = 'config.json'
    RUNTIME_FILE = 'bridge.json'
    LOG_LEVELS = %w[debug info warning error].freeze

    class ConfigError < StandardError; end

    attr_reader :bridge_port, :request_timeout_ms, :eval_ruby_enabled, :log_level, :error

    def initialize(bridge_port:, request_timeout_ms:, eval_ruby_enabled:, log_level:, error:)
      @bridge_port = bridge_port
      @request_timeout_ms = request_timeout_ms
      @eval_ruby_enabled = eval_ruby_enabled
      @log_level = log_level
      @error = error
      freeze
    end

    def self.defaults(error: nil)
      new(bridge_port: 0, request_timeout_ms: 30_000, eval_ruby_enabled: false,
          log_level: 'info', error: error)
    end

    # Reads config.json from the config directory described by `env`.
    def self.load(env: ENV)
      dir = config_dir(env: env)
      return defaults if dir.nil?

      from_file(File.join(dir, CONFIG_FILE))
    end

    # Directory holding config.json: ARCHMCP_CONFIG_DIR, else %APPDATA%\ArchitecturalMCP.
    def self.config_dir(env: ENV)
      directory_from(env, OVERRIDE_ENV) || app_dir(env, 'APPDATA')
    end

    # Directory holding bridge.json: ARCHMCP_CONFIG_DIR, else %LOCALAPPDATA%\ArchitecturalMCP.
    def self.runtime_dir(env: ENV)
      directory_from(env, OVERRIDE_ENV) || app_dir(env, 'LOCALAPPDATA')
    end

    # Path of bridge.json, or nil when no directory can be resolved.
    def self.runtime_file_path(env: ENV)
      dir = runtime_dir(env: env)
      dir && File.join(dir, RUNTIME_FILE)
    end

    def self.from_file(path)
      from_json(File.read(path, encoding: 'UTF-8'), path)
    rescue Errno::ENOENT
      defaults
    rescue SystemCallError, IOError => e
      defaults(error: "#{path}: cannot be read (#{e.class})")
    end

    def self.from_json(text, source)
      build(parse_root(text))
    rescue ConfigError => e
      defaults(error: "#{source}: #{e.message}")
    end

    def self.directory_from(env, name)
      value = env[name]
      value unless value.nil? || value.empty?
    end

    def self.app_dir(env, name)
      base = directory_from(env, name)
      base && File.join(base, APP_DIR_NAME)
    end

    def self.parse_root(text)
      root = JSON.parse(text)
      raise ConfigError, 'the top level must be a JSON object' unless root.is_a?(Hash)

      root
    rescue JSON::ParserError => e
      raise ConfigError, "invalid JSON (#{e.message})"
    end

    def self.build(root)
      bridge = section(root, 'bridge')
      port, timeout = bridge_values(bridge)
      enabled = typed(section(root, 'eval_ruby'), 'enabled', false, 'eval_ruby.enabled', [TrueClass, FalseClass])
      level = logging_level(section(root, 'logging'))

      new(bridge_port: port, request_timeout_ms: timeout, eval_ruby_enabled: enabled,
          log_level: level, error: nil)
    end

    def self.bridge_values(bridge)
      port = typed(bridge, 'port', 0, 'bridge.port', [Integer])
      raise ConfigError, "'bridge.port' must be between 0 and 65535" unless (0..65_535).cover?(port)

      timeout = typed(bridge, 'request_timeout_ms', 30_000, 'bridge.request_timeout_ms', [Integer])
      raise ConfigError, "'bridge.request_timeout_ms' must be at least 1" if timeout < 1

      [port, timeout]
    end

    def self.logging_level(logging)
      level = typed(logging, 'level', 'info', 'logging.level', [String])
      return level if LOG_LEVELS.include?(level)

      raise ConfigError, "'logging.level' must be one of #{LOG_LEVELS.join(', ')}"
    end

    def self.section(root, key)
      value = root.fetch(key, {})
      raise ConfigError, "'#{key}' must be a JSON object" unless value.is_a?(Hash)

      value
    end

    def self.typed(section, key, default, name, types)
      value = section.fetch(key, default)
      raise ConfigError, "'#{name}' has the wrong type" unless types.any? { |type| value.is_a?(type) }

      value
    end

    private_class_method :directory_from, :app_dir, :parse_root, :build, :bridge_values,
                         :logging_level, :section, :typed
  end
end
