# frozen_string_literal: true

require 'socket'
require 'securerandom'
require_relative 'errors'
require_relative 'protocol'
require_relative 'dispatcher'
require_relative 'client_connection'

module ArchitecturalMcp
  # Loopback bridge server polled by a timer (docs/architecture/bridge-protocol.md, sections 1-3
  # and 8).
  #
  # Every tick: accept waiting clients without blocking, read the available bytes without
  # blocking, and handle at most one complete request line. Nothing in a tick waits on I/O, so a
  # client cannot block the SketchUp UI thread.
  #
  # UNVERIFIED (Windows validation pack, TASK-8 experiment 2):
  # - UI.start_timer callbacks run on the main thread and keep firing at 0.1 s;
  # - accept_nonblock and read_nonblock behave inside SketchUp 2025 on Windows as in MRI;
  # - no Windows Defender Firewall prompt for a 127.0.0.1 listener in SketchUp.exe;
  # - a repeating timer may re-enter while a handler shows a modal dialog; re-entrant ticks are
  #   skipped by the guard in #tick.
  class BridgeServer
    HOST = '127.0.0.1'
    POLL_SECONDS = 0.1
    OPTIONS = %i[runtime_file logger clock dispatcher_hooks].freeze

    attr_reader :port, :token

    # `timer` responds to start(seconds, &block) -> id and stop(id).
    # Options: runtime_file (RuntimeFile or nil), logger (->(level, message)), clock (monotonic
    # seconds), dispatcher_hooks (passed to Dispatcher).
    def initialize(registry:, config:, timer:, **options)
      unknown = options.keys - OPTIONS
      raise ArgumentError, "unknown option(s): #{unknown.join(', ')}" unless unknown.empty?

      @registry = registry
      @config = config
      @timer = timer
      @runtime_file = options[:runtime_file]
      @logger = options.fetch(:logger, ->(_level, _message) {})
      @clock = options.fetch(:clock, Dispatcher::DEFAULT_CLOCK)
      @dispatcher_hooks = options.fetch(:dispatcher_hooks, {})
      @busy = false
    end

    def running?
      !@listener.nil?
    end

    def start
      raise 'bridge already running' if running?

      @token = SecureRandom.hex(32)
      @dispatcher = Dispatcher.new(registry: @registry, token: @token, config: @config,
                                   clock: @clock, **@dispatcher_hooks)
      open_listener
      @timer_id = @timer.start(POLL_SECONDS) { tick }
      @port
    rescue StandardError
      stop
      raise
    end

    def stop
      @timer.stop(@timer_id) if @timer_id
      @timer_id = nil
      drop_client('server stopping')
      @listener&.close
      @listener = nil
      @runtime_file&.delete
      nil
    end

    # One timer tick. Public so tests and non-SketchUp runners can drive the server directly.
    def tick
      return if @busy || !running?

      @busy = true
      step
    rescue StandardError => e
      log(:error, "bridge tick failed: #{e.class}")
      drop_client('internal error')
    ensure
      @busy = false
    end

    private

    def open_listener
      @listener = TCPServer.new(HOST, @config.bridge_port)
      @port = @listener.addr[1]
      @runtime_file&.write(port: @port, token: @token, protocol_version: Protocol::PROTOCOL_VERSION)
      log(:info, "bridge listening on #{HOST}:#{@port}")
    end

    # Reads the current client before accepting, so a client that closed and reconnected within
    # one tick is seen as gone (its EOF is read first) instead of being refused as busy.
    def step
      refresh_client
      accept_waiting_clients
      return unless @client

      @client.read_available
      line = @client.next_line if @client.open?
      respond(line) if line
      forget_closed_client
    end

    def refresh_client
      @client&.read_available
      forget_closed_client
    end

    def accept_waiting_clients
      loop do
        socket = @listener.accept_nonblock(exception: false)
        return if socket == :wait_readable

        @client ? refuse_busy(socket) : adopt(socket)
      end
    end

    def adopt(socket)
      @client = ClientConnection.new(socket, clock: @clock)
      log(:info, 'client connected')
    end

    def refuse_busy(socket)
      ClientConnection.refuse_busy(socket)
    end

    def respond(line)
      @client.write(@dispatcher.handle_line(@client.session, line, received_at: @clock.call))
      @client.close('session closed by handshake') if @client.session.close_requested?
    end

    def forget_closed_client
      return if @client.nil? || @client.open?

      log(:info, "client disconnected: #{@client.close_reason}")
      @client = nil
    end

    def drop_client(reason)
      @client&.close(reason)
      forget_closed_client
    end

    def log(level, message)
      @logger.call(level, message)
    end
  end
end
