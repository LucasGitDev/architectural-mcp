# frozen_string_literal: true

require 'json'
require_relative 'errors'

module ArchitecturalMcp
  # Framing and envelope handling (docs/architecture/bridge-protocol.md, sections 2, 4 and 5).
  # Pure Ruby: no sockets, no SketchUp API.
  module Protocol
    PROTOCOL_VERSION = 1
    SUPPORTED_VERSIONS = [PROTOCOL_VERSION].freeze
    MAX_MESSAGE_BYTES = 4 * 1024 * 1024 # Includes the terminating newline.
    NEWLINE = "\n"

    # A request line that cannot be decoded. `request_id` is set when the id was recoverable.
    class DecodeError < BridgeError
      attr_reader :request_id

      def initialize(code, message, request_id: nil)
        @request_id = request_id
        super(code, message)
      end
    end

    # Accumulates received bytes and yields complete lines. Feed it whatever a non-blocking read
    # returns; call next_line until it returns nil.
    class LineBuffer
      def initialize(max_bytes: MAX_MESSAGE_BYTES)
        @max_bytes = max_bytes
        @buffer = String.new(encoding: Encoding::BINARY)
      end

      def <<(bytes)
        @buffer << bytes.b
        self
      end

      # Returns the next complete line without its LF (and without a trailing CR), or nil.
      # Raises message_too_large when a line, including its LF, exceeds the limit.
      def next_line
        index = @buffer.index(NEWLINE)
        return check_unterminated if index.nil?

        raise too_large if index + 1 > @max_bytes

        line = @buffer.byteslice(0, index).delete_suffix("\r")
        @buffer = @buffer.byteslice(index + 1, @buffer.bytesize)
        line.force_encoding(Encoding::UTF_8)
      end

      # Number of buffered bytes not yet returned as a line.
      def pending_bytes
        @buffer.bytesize
      end

      private

      def check_unterminated
        raise too_large if @buffer.bytesize >= @max_bytes

        nil
      end

      def too_large
        BridgeError.new(Errors::MESSAGE_TOO_LARGE, "line exceeds #{@max_bytes} bytes")
      end
    end

    def self.decode_request(line)
      obj = parse_object(line)
      request_id = obj['id']
      raise DecodeError.new(Errors::INVALID_REQUEST, "message has no valid 'id'") unless valid_id?(request_id)

      build_request(obj, request_id)
    end

    def self.encode(message)
      data = "#{JSON.generate(message)}#{NEWLINE}"
      if data.bytesize > MAX_MESSAGE_BYTES
        raise BridgeError.new(Errors::MESSAGE_TOO_LARGE,
                              "response is #{data.bytesize} bytes; the limit is #{MAX_MESSAGE_BYTES}")
      end

      data
    end

    def self.success(id, result)
      { 'id' => id, 'result' => result }
    end

    def self.failure(id, error)
      { 'id' => id, 'error' => error.to_h }
    end

    def self.valid_id?(id)
      id.is_a?(String) || id.is_a?(Integer)
    end

    def self.parse_object(line)
      text = line.to_s.dup.force_encoding(Encoding::UTF_8)
      raise DecodeError.new(Errors::PARSE_ERROR, 'line is not valid UTF-8') unless text.valid_encoding?

      obj = JSON.parse(text)
      raise DecodeError.new(Errors::INVALID_REQUEST, 'message must be a JSON object') unless obj.is_a?(Hash)

      obj
    rescue JSON::ParserError => e
      raise DecodeError.new(Errors::PARSE_ERROR, "line is not valid JSON: #{e.message}")
    end

    def self.build_request(obj, request_id)
      {
        'id' => request_id,
        'method' => request_method(obj, request_id),
        'params' => request_params(obj, request_id),
        'timeout_ms' => request_timeout(obj, request_id)
      }
    end

    def self.request_method(obj, request_id)
      method = obj['method']
      return method if method.is_a?(String) && !method.empty?

      raise malformed(request_id, "'method' must be a non-empty string")
    end

    def self.request_params(obj, request_id)
      params = obj.fetch('params', {})
      return params if params.is_a?(Hash)

      raise malformed(request_id, "'params' must be a JSON object")
    end

    def self.request_timeout(obj, request_id)
      timeout_ms = obj['timeout_ms']
      return timeout_ms if timeout_ms.nil? || timeout_ms.is_a?(Integer)

      raise malformed(request_id, "'timeout_ms' must be an integer")
    end

    def self.malformed(request_id, message)
      DecodeError.new(Errors::INVALID_REQUEST, message, request_id: request_id)
    end

    private_class_method :valid_id?, :parse_object, :build_request, :request_method,
                         :request_params, :request_timeout, :malformed
  end
end
