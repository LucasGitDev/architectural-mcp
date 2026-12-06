# frozen_string_literal: true

require_relative 'errors'
require_relative 'protocol'
require_relative 'version'
require_relative 'build_info'

module ArchitecturalMcp
  # The first exchange on every connection: bridge.hello (docs/architecture/bridge-protocol.md,
  # section 4). Every failure closes the connection, so the caller must check
  # `session.close_requested?` after writing the response.
  class Handshake
    METHOD = 'bridge.hello'

    def initialize(token:, config:, registry:, build_info: BuildInfo.load)
      raise ArgumentError, 'token must be a non-empty String' unless token.is_a?(String) && !token.empty?

      @token = token
      @config = config
      @registry = registry
      @build_info = build_info
    end

    # Returns the hello result, or raises BridgeError after closing the session.
    def call(session, request)
      refuse(session, Errors::AUTH_REQUIRED, "the first message must be #{METHOD}") unless request['method'] == METHOD

      params = request['params']
      verify_version(session, params['protocol_version'])
      verify_token(session, params['token'])
      session.authenticate!
      result
    end

    private

    def refuse(session, code, message, data: {})
      session.request_close!
      raise BridgeError.new(code, message, data: data)
    end

    def verify_version(session, version)
      return if version.is_a?(Integer) && Protocol::SUPPORTED_VERSIONS.include?(version)

      refuse(session, Errors::PROTOCOL_VERSION_UNSUPPORTED,
             "protocol_version must be one of #{Protocol::SUPPORTED_VERSIONS.join(', ')}",
             data: { 'supported' => Protocol::SUPPORTED_VERSIONS })
    end

    def verify_token(session, token)
      unless token.is_a?(String)
        refuse(session, Errors::INVALID_PARAMS, "'token' must be a string",
               data: { 'errors' => [{ 'field' => 'token', 'reason' => 'must be a string' }] })
      end
      refuse(session, Errors::AUTH_FAILED, 'token does not match') unless secure_equal?(token, @token)
    end

    # Compares every byte of two equal-length strings, so the time taken does not depend on where
    # they differ. A length mismatch returns early; the expected token length is not secret.
    def secure_equal?(given, expected)
      return false unless given.bytesize == expected.bytesize

      difference = 0
      given.each_byte.with_index { |byte, index| difference |= byte ^ expected.getbyte(index) }
      difference.zero?
    end

    def result
      {
        'protocol_version' => Protocol::PROTOCOL_VERSION,
        'extension_version' => VERSION,
        'extension_commit' => @build_info.commit,
        'sketchup_version' => sketchup_version,
        'ruby_version' => RUBY_VERSION,
        'methods' => @registry.names,
        'eval_ruby_enabled' => @config.eval_ruby_enabled
      }
    end

    def sketchup_version
      return nil unless defined?(::Sketchup) && ::Sketchup.respond_to?(:version)

      ::Sketchup.version
    end
  end
end
