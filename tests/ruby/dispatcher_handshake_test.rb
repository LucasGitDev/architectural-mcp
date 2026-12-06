# frozen_string_literal: true

require_relative 'test_helper'

# bridge.hello: auth order, version, token and the success result.
class DispatcherHandshakeTest < Minitest::Test
  def dispatcher_and_session
    build_dispatcher(authenticated: false)
  end

  def send_request(dispatcher, session, request)
    reply(dispatcher.handle_line(session, line(request)))
  end

  def test_first_message_must_be_hello
    dispatcher, session = dispatcher_and_session
    response = send_request(dispatcher, session, { 'id' => 'p', 'method' => 'bridge.ping' })
    assert_equal 'auth_required', response.dig('error', 'code')
    assert_equal 'p', response['id']
    assert session.close_requested?
    refute session.authenticated?
  end

  def test_unauthenticated_sketchup_call_is_refused
    dispatcher, session = dispatcher_and_session
    response = send_request(dispatcher, session, { 'id' => 1, 'method' => 'sketchup.x' })
    assert_equal 'auth_required', response.dig('error', 'code')
  end

  def test_malformed_first_message_is_refused_and_closes
    dispatcher, session = dispatcher_and_session
    response = reply(dispatcher.handle_line(session, "not json\n"))
    assert_equal 'parse_error', response.dig('error', 'code')
    assert_nil response['id']
    assert session.close_requested?
  end

  def test_wrong_protocol_version_is_refused_with_supported_list
    dispatcher, session = dispatcher_and_session
    response = send_request(dispatcher, session, hello_request(protocol_version: 2))
    assert_equal 'protocol_version_unsupported', response.dig('error', 'code')
    assert_equal({ 'supported' => [1] }, response.dig('error', 'data'))
    assert session.close_requested?
    refute session.authenticated?
  end

  def test_missing_or_non_integer_protocol_version_is_unsupported
    dispatcher, session = dispatcher_and_session
    request = { 'id' => 'h', 'method' => 'bridge.hello', 'params' => { 'token' => BridgeTestSupport::TOKEN } }
    assert_equal 'protocol_version_unsupported', send_request(dispatcher, session, request).dig('error', 'code')

    dispatcher, session = dispatcher_and_session
    assert_equal 'protocol_version_unsupported',
                 send_request(dispatcher, session, hello_request(protocol_version: '1')).dig('error', 'code')
  end

  def test_wrong_token_is_auth_failed_and_closes
    dispatcher, session = dispatcher_and_session
    response = send_request(dispatcher, session, hello_request(token: 'cd' * 32))
    assert_equal 'auth_failed', response.dig('error', 'code')
    assert_equal 'h-1', response['id']
    assert session.close_requested?
    refute session.authenticated?
  end

  def test_token_of_another_length_is_auth_failed
    dispatcher, session = dispatcher_and_session
    assert_equal 'auth_failed', send_request(dispatcher, session, hello_request(token: 'ab')).dig('error', 'code')

    dispatcher, session = dispatcher_and_session
    longer = "#{BridgeTestSupport::TOKEN}00"
    assert_equal 'auth_failed', send_request(dispatcher, session, hello_request(token: longer)).dig('error', 'code')
  end

  def test_token_differing_in_one_byte_is_auth_failed
    dispatcher, session = dispatcher_and_session
    one_off = "#{BridgeTestSupport::TOKEN[0..-2]}c"
    assert_equal 'auth_failed', send_request(dispatcher, session, hello_request(token: one_off)).dig('error', 'code')
  end

  def test_token_that_is_not_a_string_is_invalid_params
    dispatcher, session = dispatcher_and_session
    response = send_request(dispatcher, session, hello_request(token: 42))
    assert_equal 'invalid_params', response.dig('error', 'code')
    assert session.close_requested?
  end

  def test_successful_hello_returns_the_handshake_fields
    registry = ArchitecturalMcp::MethodRegistry.new
    registry.register('sketchup.list_scenes', idempotent: true, modifies_model: false,
                                              writes_files: false, destructive: false) { { 'scenes' => [] } }
    dispatcher, session = build_dispatcher(registry: registry, authenticated: false,
                                           config: config_with(eval_ruby: true))
    response = send_request(dispatcher, session, hello_request)

    result = response.fetch('result')
    assert_equal 'h-1', response['id']
    assert_equal 1, result['protocol_version']
    assert_equal ArchitecturalMcp::VERSION, result['extension_version']
    assert_kind_of String, result['extension_commit']
    refute_empty result['extension_commit']
    assert_equal '25.0.0', result['sketchup_version']
    assert_equal RUBY_VERSION, result['ruby_version']
    assert_equal ['sketchup.list_scenes'], result['methods']
    assert result['eval_ruby_enabled']
    refute session.close_requested?
    assert session.authenticated?
  end

  def test_hello_again_after_authentication_is_invalid_request
    dispatcher, session = build_dispatcher
    response = send_request(dispatcher, session, hello_request(id: 'again'))
    assert_equal 'invalid_request', response.dig('error', 'code')
    assert session.authenticated?
    refute session.close_requested?
  end
end
