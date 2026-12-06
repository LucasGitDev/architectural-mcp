# frozen_string_literal: true

require_relative 'test_helper'

# Encoding of responses and the success and failure envelopes.
class ProtocolEncodeTest < Minitest::Test
  Protocol = ArchitecturalMcp::Protocol

  def test_encodes_compact_json_with_a_single_trailing_newline
    encoded = Protocol.encode(Protocol.success('a', { 'x' => 1 }))
    assert_equal "{\"id\":\"a\",\"result\":{\"x\":1}}\n", encoded
  end

  def test_refuses_an_oversized_message
    huge = { 'id' => 'a', 'result' => { 'data' => 'x' * Protocol::MAX_MESSAGE_BYTES } }
    error = assert_raises(ArchitecturalMcp::BridgeError) { Protocol.encode(huge) }
    assert_equal 'message_too_large', error.code
  end

  def test_success_and_failure_envelopes
    assert_equal({ 'id' => 1, 'result' => { 'ok' => true } }, Protocol.success(1, { 'ok' => true }))
    error = ArchitecturalMcp::BridgeError.new('not_found', 'no scene', data: { 'name' => 'S1' })
    assert_equal({ 'id' => nil,
                   'error' => { 'code' => 'not_found', 'message' => 'no scene',
                                'data' => { 'name' => 'S1' } } },
                 Protocol.failure(nil, error))
  end
end
