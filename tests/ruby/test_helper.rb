# frozen_string_literal: true

require 'minitest/autorun'
require 'json'

EXTENSION_DIR = File.expand_path('../../extension', __dir__)
$LOAD_PATH.unshift(EXTENSION_DIR) unless $LOAD_PATH.include?(EXTENSION_DIR)

require_relative 'support/sketchup_stub'
require 'architectural_mcp/errors'
require 'architectural_mcp/protocol'
require 'architectural_mcp/config'
require 'architectural_mcp/method_registry'
require 'architectural_mcp/dispatcher'

# Shared fixtures for the dispatcher and protocol suites.
module BridgeTestSupport
  TOKEN = ('ab' * 32).freeze

  def line(hash)
    "#{JSON.generate(hash)}\n"
  end

  def reply(encoded)
    JSON.parse(encoded)
  end

  def hello_request(token: TOKEN, protocol_version: 1, id: 'h-1')
    { 'id' => id, 'method' => 'bridge.hello',
      'params' => { 'protocol_version' => protocol_version, 'token' => token } }
  end

  def config_with(eval_ruby: false)
    ArchitecturalMcp::Config.new(bridge_port: 0, request_timeout_ms: 30_000,
                                 eval_ruby_enabled: eval_ruby, log_level: 'info', error: nil)
  end

  # Returns a dispatcher and an authenticated session unless `authenticated: false`.
  def build_dispatcher(registry: ArchitecturalMcp::MethodRegistry.new, config: config_with,
                       authenticated: true, **)
    dispatcher = ArchitecturalMcp::Dispatcher.new(registry: registry, token: TOKEN,
                                                  config: config, **)
    session = ArchitecturalMcp::Dispatcher::Session.new
    authenticate(dispatcher, session) if authenticated
    [dispatcher, session]
  end

  def authenticate(dispatcher, session)
    response = reply(dispatcher.handle_line(session, line(hello_request)))
    raise "handshake failed in test setup: #{response.inspect}" unless response.key?('result')

    session
  end
end

Minitest::Test.include(BridgeTestSupport)
