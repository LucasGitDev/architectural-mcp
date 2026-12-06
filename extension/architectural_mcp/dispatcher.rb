# frozen_string_literal: true

require 'time'
require_relative 'errors'
require_relative 'handshake'
require_relative 'model_operation'
require_relative 'protocol'
require_relative 'session'

module ArchitecturalMcp
  # Turns one request line into one response line (bridge-protocol.md, sections 4 to 9).
  #
  # Pure Ruby. SketchUp is reached only through the injected hooks: `model_provider` (default
  # `Sketchup.active_model`), `file_exists` (default `File.exist?`) and `clock` (default
  # monotonic seconds). Tests inject fakes.
  class Dispatcher
    PING = 'bridge.ping'
    EVAL_RUBY = 'eval.ruby'
    HOOKS = %i[model_provider file_exists clock].freeze
    Session = ArchitecturalMcp::Session

    DEFAULT_CLOCK = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
    DEFAULT_MODEL_PROVIDER = -> { Sketchup.active_model }
    DEFAULT_FILE_EXISTS = ->(path) { File.exist?(path) }

    def initialize(registry:, token:, config:, **hooks)
      unknown = hooks.keys - HOOKS
      raise ArgumentError, "unknown keyword(s): #{unknown.join(', ')}" unless unknown.empty?

      @registry = registry
      @config = config
      @handshake = Handshake.new(token: token, config: config, registry: registry)
      @model_provider = hooks.fetch(:model_provider, DEFAULT_MODEL_PROVIDER)
      @file_exists = hooks.fetch(:file_exists, DEFAULT_FILE_EXISTS)
      @clock = hooks.fetch(:clock, DEFAULT_CLOCK)
    end

    # Handles one request line and returns the encoded response line (ends with LF).
    # `received_at` is a reading of the injected clock taken when the line arrived. It drives the
    # timeout_ms check and may be nil.
    def handle_line(session, line, received_at: nil)
      encode_response(dispatch(session, line, received_at))
    end

    private

    def encode_response(response)
      Protocol.encode(response)
    rescue BridgeError => e
      Protocol.encode(Protocol.failure(response['id'], e))
    rescue StandardError
      Protocol.encode(Protocol.failure(response['id'], internal_error))
    end

    def dispatch(session, line, received_at)
      request = Protocol.decode_request(line)
      guarded(session, request, received_at)
    rescue Protocol::DecodeError => e
      session.request_close! unless session.authenticated?
      Protocol.failure(e.request_id, e)
    end

    def guarded(session, request, received_at)
      Protocol.success(request['id'], invoke(session, request, received_at))
    rescue BridgeError => e
      Protocol.failure(request['id'], e)
    rescue StandardError
      Protocol.failure(request['id'], internal_error)
    end

    def invoke(session, request, received_at)
      return @handshake.call(session, request) unless session.authenticated?

      serve(request, received_at)
    end

    def serve(request, received_at)
      method = request['method']
      if method == Handshake::METHOD
        raise BridgeError.new(Errors::INVALID_REQUEST, "#{method} is only valid as the first message")
      end

      enforce_deadline!(request, received_at)
      return { 'pong' => true, 'time' => Time.now.utc.iso8601 } if method == PING

      if method == EVAL_RUBY && !@config.eval_ruby_enabled
        raise BridgeError.new(Errors::EVAL_DISABLED, 'eval.ruby is disabled in config.json')
      end

      call_registered(request)
    end

    def call_registered(request)
      entry = @registry.fetch(request['method'])
      raise BridgeError.new(Errors::UNKNOWN_METHOD, "unknown method: #{request['method']}") if entry.nil?

      params = request['params']
      require_confirmation!(entry, params)
      refuse_existing_file!(entry, params)
      run(entry, params)
    end

    def enforce_deadline!(request, received_at)
      timeout_ms = request['timeout_ms']
      return if timeout_ms.nil? || received_at.nil?
      return if @clock.call < received_at + (timeout_ms / 1000.0)

      raise BridgeError.new(Errors::DEADLINE_EXCEEDED,
                            "#{request['method']} was not started: timeout_ms has passed")
    end

    def require_confirmation!(entry, params)
      return unless entry.destructive
      return if params['confirm'] == true

      raise BridgeError.new(Errors::CONFIRMATION_REQUIRED,
                            "#{entry.name} is destructive; send confirm: true")
    end

    def refuse_existing_file!(entry, params)
      return unless entry.writes_files

      path = params['path']
      return unless path.is_a?(String) && @file_exists.call(path)
      return if params['overwrite'] == true

      raise BridgeError.new(Errors::FILE_EXISTS, 'the target file exists; send overwrite: true',
                            data: { 'path' => path })
    end

    def run(entry, params)
      result = entry.modifies_model ? run_in_model(entry, params) : entry.handler.call(params, nil)
      raise BridgeError.new(Errors::INTERNAL_ERROR, 'handler did not return an object') unless result.is_a?(Hash)

      entry.modifies_model ? result.merge('operation' => entry.name) : result
    end

    def run_in_model(entry, params)
      model = @model_provider.call
      ModelOperation.run(entry.name, model) { entry.handler.call(params, model) }
    end

    def internal_error
      BridgeError.new(Errors::INTERNAL_ERROR, 'internal error')
    end
  end
end
