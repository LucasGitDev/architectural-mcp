# frozen_string_literal: true

module ArchitecturalMcp
  # Stable wire error codes (docs/architecture/bridge-protocol.md, section 6).
  # Client-side codes (timeout, connection_lost, bridge_unavailable) are never sent by the extension.
  module Errors
    AUTH_REQUIRED = 'auth_required'
    AUTH_FAILED = 'auth_failed'
    PROTOCOL_VERSION_UNSUPPORTED = 'protocol_version_unsupported'
    BUSY = 'busy'
    PARSE_ERROR = 'parse_error'
    INVALID_REQUEST = 'invalid_request'
    MESSAGE_TOO_LARGE = 'message_too_large'
    UNKNOWN_METHOD = 'unknown_method'
    INVALID_PARAMS = 'invalid_params'
    NOT_FOUND = 'not_found'
    CONFIRMATION_REQUIRED = 'confirmation_required'
    FILE_EXISTS = 'file_exists'
    EVAL_DISABLED = 'eval_disabled'
    EVAL_REJECTED = 'eval_rejected'
    DEADLINE_EXCEEDED = 'deadline_exceeded'
    OPERATION_FAILED = 'operation_failed'
    INTERNAL_ERROR = 'internal_error'

    CODES = [
      AUTH_REQUIRED, AUTH_FAILED, PROTOCOL_VERSION_UNSUPPORTED, BUSY, PARSE_ERROR,
      INVALID_REQUEST, MESSAGE_TOO_LARGE, UNKNOWN_METHOD, INVALID_PARAMS, NOT_FOUND,
      CONFIRMATION_REQUIRED, FILE_EXISTS, EVAL_DISABLED, EVAL_REJECTED, DEADLINE_EXCEEDED,
      OPERATION_FAILED, INTERNAL_ERROR
    ].freeze
  end

  # An error reported to the client as the `error` object of a response.
  class BridgeError < StandardError
    attr_reader :code, :data

    def initialize(code, message = code, data: {})
      raise ArgumentError, "unknown wire error code: #{code.inspect}" unless Errors::CODES.include?(code)

      @code = code
      @data = data.freeze
      super(message)
    end

    def to_h
      { 'code' => code, 'message' => message, 'data' => data }
    end
  end
end
