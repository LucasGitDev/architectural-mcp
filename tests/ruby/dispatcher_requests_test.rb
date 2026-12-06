# frozen_string_literal: true

require_relative 'test_helper'

# Dispatch after the handshake: errors, operations, safety flags, deadlines and eval.
class DispatcherRequestsTest < Minitest::Test
  Registry = ArchitecturalMcp::MethodRegistry

  def registry_with(name, **flags, &handler)
    registry = Registry.new
    defaults = { idempotent: true, modifies_model: false, writes_files: false, destructive: false }
    registry.register(name, **defaults, **flags, &handler || proc { { 'ok' => true } })
    registry
  end

  def setup
    Sketchup.reset!
  end

  def send_request(dispatcher, session, request)
    reply(dispatcher.handle_line(session, line(request)))
  end

  def test_ping_returns_pong_and_an_iso_time
    dispatcher, session = build_dispatcher
    response = send_request(dispatcher, session, { 'id' => 'p', 'method' => 'bridge.ping' })
    assert_equal true, response.dig('result', 'pong')
    assert_match(/\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z\z/, response.dig('result', 'time'))
  end

  def test_unknown_method_is_unknown_method
    dispatcher, session = build_dispatcher
    response = send_request(dispatcher, session, { 'id' => 9, 'method' => 'sketchup.nope' })
    assert_equal 9, response['id']
    assert_equal 'unknown_method', response.dig('error', 'code')
  end

  def test_success_echoes_the_id_and_wraps_the_result
    dispatcher, session = build_dispatcher(registry: registry_with('sketchup.read'))
    response = send_request(dispatcher, session, { 'id' => 'r', 'method' => 'sketchup.read' })
    assert_equal({ 'id' => 'r', 'result' => { 'ok' => true } }, response)
  end

  def test_handler_bridge_error_passes_through
    registry = registry_with('sketchup.find') { raise ArchitecturalMcp::BridgeError.new('not_found', 'no entity', data: { 'id' => 3 }) }
    dispatcher, session = build_dispatcher(registry: registry)
    response = send_request(dispatcher, session, { 'id' => 'f', 'method' => 'sketchup.find' })
    assert_equal({ 'code' => 'not_found', 'message' => 'no entity', 'data' => { 'id' => 3 } },
                 response['error'])
  end

  def test_other_exceptions_become_a_generic_internal_error
    secret = 'C:/private/path/secret.rb'
    registry = registry_with('sketchup.boom') { raise "failure at #{secret}" }
    dispatcher, session = build_dispatcher(registry: registry)
    response = send_request(dispatcher, session, { 'id' => 'b', 'method' => 'sketchup.boom' })
    assert_equal 'internal_error', response.dig('error', 'code')
    assert_equal 'internal error', response.dig('error', 'message')
    refute_includes JSON.generate(response), secret
    refute_includes JSON.generate(response), 'backtrace'
  end

  def test_a_handler_that_does_not_return_an_object_is_internal_error
    registry = registry_with('sketchup.bad') { 'Success' }
    dispatcher, session = build_dispatcher(registry: registry)
    response = send_request(dispatcher, session, { 'id' => 'x', 'method' => 'sketchup.bad' })
    assert_equal 'internal_error', response.dig('error', 'code')
  end

  def test_model_methods_run_in_one_named_operation_and_commit
    model = Sketchup::FakeModel.new
    registry = registry_with('sketchup.tag', modifies_model: true, idempotent: false) do |params, received|
      assert_same model, received
      { 'tagged' => params['name'] }
    end
    dispatcher, session = build_dispatcher(registry: registry, model_provider: -> { model })
    response = send_request(dispatcher, session,
                            { 'id' => 't', 'method' => 'sketchup.tag', 'params' => { 'name' => 'wall' } })

    assert_equal({ 'tagged' => 'wall', 'operation' => 'sketchup.tag' }, response['result'])
    assert_equal [[:start_operation, 'sketchup.tag', true], [:commit_operation]], model.calls
  end

  def test_model_method_exception_aborts_and_maps_to_operation_failed
    model = Sketchup::FakeModel.new
    registry = registry_with('sketchup.break', modifies_model: true) { raise ArgumentError, 'bad geometry' }
    dispatcher, session = build_dispatcher(registry: registry, model_provider: -> { model })
    response = send_request(dispatcher, session, { 'id' => 'o', 'method' => 'sketchup.break' })

    assert_equal 'operation_failed', response.dig('error', 'code')
    assert_equal({ 'exception' => 'ArgumentError' }, response.dig('error', 'data'))
    assert_equal [[:start_operation, 'sketchup.break', true], [:abort_operation]], model.calls
  end

  def test_model_method_bridge_error_aborts_and_keeps_its_code
    model = Sketchup::FakeModel.new
    registry = registry_with('sketchup.gone', modifies_model: true) do
      raise ArchitecturalMcp::BridgeError.new('not_found', 'no entity')
    end
    dispatcher, session = build_dispatcher(registry: registry, model_provider: -> { model })
    response = send_request(dispatcher, session, { 'id' => 'g', 'method' => 'sketchup.gone' })

    assert_equal 'not_found', response.dig('error', 'code')
    assert_equal [[:start_operation, 'sketchup.gone', true], [:abort_operation]], model.calls
  end

  def test_model_is_not_touched_for_read_only_methods
    dispatcher, session = build_dispatcher(registry: registry_with('sketchup.read'),
                                           model_provider: -> { flunk 'model must not be requested' })
    response = send_request(dispatcher, session, { 'id' => 'r', 'method' => 'sketchup.read' })
    assert_equal({ 'ok' => true }, response['result'])
    assert_empty Sketchup.active_model.calls
  end

  def test_default_model_provider_is_the_sketchup_active_model
    registry = registry_with('sketchup.tag', modifies_model: true) { {} }
    dispatcher, session = build_dispatcher(registry: registry)
    send_request(dispatcher, session, { 'id' => 'd', 'method' => 'sketchup.tag' })
    assert_equal :commit_operation, Sketchup.active_model.calls.last.first
  end

  def test_destructive_methods_need_confirm_true
    ran = false
    registry = registry_with('sketchup.erase', destructive: true, idempotent: false) do
      ran = true
      {}
    end
    dispatcher, session = build_dispatcher(registry: registry)

    refused = send_request(dispatcher, session,
                           { 'id' => 1, 'method' => 'sketchup.erase', 'params' => { 'confirm' => 'yes' } })
    assert_equal 'confirmation_required', refused.dig('error', 'code')
    refute ran

    accepted = send_request(dispatcher, session,
                            { 'id' => 2, 'method' => 'sketchup.erase', 'params' => { 'confirm' => true } })
    assert_equal({}, accepted['result'])
    assert ran
  end

  def test_writes_files_refuses_an_existing_path_without_overwrite
    ran = false
    registry = registry_with('layout.export', writes_files: true, idempotent: false) do
      ran = true
      {}
    end
    dispatcher, session = build_dispatcher(registry: registry, file_exists: ->(path) { path == 'exists.layout' })

    refused = send_request(dispatcher, session,
                           { 'id' => 1, 'method' => 'layout.export', 'params' => { 'path' => 'exists.layout' } })
    assert_equal 'file_exists', refused.dig('error', 'code')
    assert_equal({ 'path' => 'exists.layout' }, refused.dig('error', 'data'))
    refute ran

    request = { 'id' => 2, 'method' => 'layout.export',
                'params' => { 'path' => 'exists.layout', 'overwrite' => true } }
    overwritten = send_request(dispatcher, session, request)
    assert overwritten.key?('result')
    assert ran
  end

  def test_writes_files_allows_a_new_path
    registry = registry_with('layout.export', writes_files: true, idempotent: false) { {} }
    dispatcher, session = build_dispatcher(registry: registry, file_exists: ->(_path) { false })
    response = send_request(dispatcher, session,
                            { 'id' => 1, 'method' => 'layout.export', 'params' => { 'path' => 'new.layout' } })
    assert response.key?('result')
  end

  def test_deadline_passed_before_dispatch_skips_the_handler
    ran = false
    registry = registry_with('sketchup.slow') do
      ran = true
      {}
    end
    now = 100.0
    dispatcher, session = build_dispatcher(registry: registry, clock: -> { now })
    request = { 'id' => 'd', 'method' => 'sketchup.slow', 'timeout_ms' => 500 }

    now = 100.6
    response = reply(dispatcher.handle_line(session, line(request), received_at: 100.0))
    assert_equal 'deadline_exceeded', response.dig('error', 'code')
    refute ran
  end

  def test_deadline_not_yet_passed_runs_the_handler
    registry = registry_with('sketchup.slow') { { 'done' => true } }
    dispatcher, session = build_dispatcher(registry: registry, clock: -> { 100.2 })
    request = { 'id' => 'd', 'method' => 'sketchup.slow', 'timeout_ms' => 500 }
    response = reply(dispatcher.handle_line(session, line(request), received_at: 100.0))
    assert_equal({ 'done' => true }, response['result'])
  end

  def test_no_deadline_check_without_received_at_or_timeout
    registry = registry_with('sketchup.slow') { { 'done' => true } }
    dispatcher, session = build_dispatcher(registry: registry, clock: -> { 1_000.0 })
    assert reply(dispatcher.handle_line(session,
                                        line({ 'id' => 1, 'method' => 'sketchup.slow',
                                               'timeout_ms' => 1 }))).key?('result')
    assert reply(dispatcher.handle_line(session, line({ 'id' => 2, 'method' => 'sketchup.slow' }),
                                        received_at: 0.0)).key?('result')
  end

  def test_eval_ruby_is_refused_when_disabled_even_if_registered
    registry = registry_with('eval.ruby') { { 'value' => 1 } }
    dispatcher, session = build_dispatcher(registry: registry, config: config_with(eval_ruby: false))
    response = send_request(dispatcher, session,
                            { 'id' => 'e', 'method' => 'eval.ruby', 'params' => { 'code' => '1' } })
    assert_equal 'eval_disabled', response.dig('error', 'code')
  end

  def test_eval_ruby_without_registration_is_unknown_when_enabled
    dispatcher, session = build_dispatcher(config: config_with(eval_ruby: true))
    response = send_request(dispatcher, session, { 'id' => 'e', 'method' => 'eval.ruby' })
    assert_equal 'unknown_method', response.dig('error', 'code')
  end

  def test_malformed_request_after_handshake_keeps_the_session_open
    dispatcher, session = build_dispatcher
    response = reply(dispatcher.handle_line(session, "[1]\n"))
    assert_equal 'invalid_request', response.dig('error', 'code')
    refute session.close_requested?
    assert session.authenticated?
  end

  def test_oversized_response_becomes_message_too_large
    registry = registry_with('sketchup.big') { { 'data' => 'x' * (4 * 1024 * 1024) } }
    dispatcher, session = build_dispatcher(registry: registry)
    response = send_request(dispatcher, session, { 'id' => 'big', 'method' => 'sketchup.big' })
    assert_equal 'big', response['id']
    assert_equal 'message_too_large', response.dig('error', 'code')
  end
end
