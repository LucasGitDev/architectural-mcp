# frozen_string_literal: true

require_relative 'test_helper'

# BridgeError: stable codes, default message and to_h.
class BridgeErrorTest < Minitest::Test
  def test_unknown_codes_are_rejected
    assert_raises(ArgumentError) { ArchitecturalMcp::BridgeError.new('timeout', 'client-side only') }
  end

  def test_message_defaults_to_the_code_and_data_to_empty
    error = ArchitecturalMcp::BridgeError.new('busy')
    assert_equal 'busy', error.message
    assert_equal({}, error.data)
    assert_equal({ 'code' => 'busy', 'message' => 'busy', 'data' => {} }, error.to_h)
  end
end
