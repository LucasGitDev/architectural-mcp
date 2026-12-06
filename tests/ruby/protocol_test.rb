# frozen_string_literal: true

require_relative 'test_helper'

# Request decoding and the error codes it raises.
class ProtocolDecodeTest < Minitest::Test
  Protocol = ArchitecturalMcp::Protocol

  def decode_error(text)
    assert_raises(Protocol::DecodeError) { Protocol.decode_request(text) }
  end

  def test_decodes_a_valid_request_with_defaults
    request = Protocol.decode_request('{"id":"a","method":"bridge.ping"}')
    assert_equal({ 'id' => 'a', 'method' => 'bridge.ping', 'params' => {}, 'timeout_ms' => nil },
                 request)
  end

  def test_accepts_integer_ids_and_timeout
    request = Protocol.decode_request('{"id":7,"method":"x.y","params":{"k":1},"timeout_ms":500}')
    assert_equal 7, request['id']
    assert_equal({ 'k' => 1 }, request['params'])
    assert_equal 500, request['timeout_ms']
  end

  def test_bad_json_is_parse_error_without_id
    error = decode_error('{"id":')
    assert_equal 'parse_error', error.code
    assert_nil error.request_id
  end

  def test_invalid_utf8_is_parse_error
    error = decode_error("{\"id\":\"\xff\"}".b)
    assert_equal 'parse_error', error.code
  end

  def test_non_object_is_invalid_request
    assert_equal 'invalid_request', decode_error('[1,2]').code
    assert_equal 'invalid_request', decode_error('null').code
  end

  def test_missing_id_is_invalid_request_without_id
    error = decode_error('{"method":"bridge.ping"}')
    assert_equal 'invalid_request', error.code
    assert_nil error.request_id
  end

  def test_id_of_the_wrong_type_is_invalid_request_without_id
    [1.5, true, nil, ['a'], { 'x' => 1 }].each do |bad|
      error = decode_error(JSON.generate('id' => bad, 'method' => 'bridge.ping'))
      assert_equal 'invalid_request', error.code, "id #{bad.inspect}"
      assert_nil error.request_id
    end
  end

  def test_missing_method_keeps_the_id
    error = decode_error('{"id":"a"}')
    assert_equal 'invalid_request', error.code
    assert_equal 'a', error.request_id
  end

  def test_method_must_be_a_non_empty_string
    assert_equal 'invalid_request', decode_error('{"id":1,"method":""}').code
    assert_equal 'invalid_request', decode_error('{"id":1,"method":3}').code
  end

  def test_params_must_be_an_object_and_keep_the_id
    error = decode_error('{"id":"a","method":"bridge.ping","params":[1]}')
    assert_equal 'invalid_request', error.code
    assert_equal 'a', error.request_id
    assert_equal 'invalid_request', decode_error('{"id":"a","method":"x.y","params":null}').code
  end

  def test_timeout_must_be_an_integer
    error = decode_error('{"id":"a","method":"bridge.ping","timeout_ms":"5"}')
    assert_equal 'invalid_request', error.code
    assert_equal 'a', error.request_id
  end
end
