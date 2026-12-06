# frozen_string_literal: true

require_relative 'errors'
require_relative 'protocol'
require_relative 'session'

module ArchitecturalMcp
  # One accepted bridge client: non-blocking reads into a line buffer, the handshake session,
  # and the partial-line timer (docs/architecture/bridge-protocol.md, sections 3 and 8).
  class ClientConnection
    READ_CHUNK = 64 * 1024
    PARTIAL_LINE_TIMEOUT_S = 5.0

    attr_reader :session, :close_reason

    # A second client gets one `busy` error line and is closed (bridge-protocol.md section 3).
    # Never blocks.
    def self.refuse_busy(socket)
      error = BridgeError.new(Errors::BUSY, 'another client is connected')
      socket.write_nonblock(Protocol.encode(Protocol.failure(nil, error)), exception: false)
    ensure
      socket.close
    end

    def initialize(socket, clock:)
      @socket = socket
      @clock = clock
      @buffer = Protocol::LineBuffer.new
      @session = Session.new
      @partial_since = nil
      @close_reason = nil
    end

    def open?
      @close_reason.nil?
    end

    # Moves every available byte into the buffer without waiting.
    def read_available
      loop do
        data = @socket.read_nonblock(READ_CHUNK, exception: false)
        return if data == :wait_readable
        return close('client closed the connection') if data.nil?

        @buffer << data
      end
    rescue SystemCallError, IOError
      close('connection error')
    end

    # Returns the next complete line, or nil. Closes the connection after answering an oversized
    # line, or when a partial line has waited longer than PARTIAL_LINE_TIMEOUT_S.
    def next_line
      line = @buffer.next_line
      line.nil? ? track_partial_line : (@partial_since = nil)
      line
    rescue BridgeError => e
      write(Protocol.encode(Protocol.failure(nil, e)))
      close('message too large')
      nil
    end

    # Responses are small; a blocking write is accepted. UNVERIFIED inside SketchUp on Windows.
    def write(encoded)
      @socket.write(encoded) if open?
    rescue SystemCallError, IOError
      close('write failed')
    end

    def close(reason)
      return nil unless open?

      @close_reason = reason
      @socket.close unless @socket.closed?
      nil
    end

    private

    def track_partial_line
      return @partial_since = nil if @buffer.pending_bytes.zero?

      @partial_since ||= @clock.call
      close('partial line timed out') if @clock.call - @partial_since >= PARTIAL_LINE_TIMEOUT_S
    end
  end
end
