# frozen_string_literal: true

require_relative 'test_helper'

# Framing: splitting, CRLF, UTF-8 and the 4 MiB limit.
class LineBufferTest < Minitest::Test
  def setup
    @buffer = ArchitecturalMcp::Protocol::LineBuffer.new(max_bytes: 16)
  end

  def test_returns_nil_until_a_newline_arrives
    @buffer << 'abc'
    assert_nil @buffer.next_line
  end

  def test_splits_several_lines_from_one_chunk
    @buffer << "one\ntwo\n"
    assert_equal 'one', @buffer.next_line
    assert_equal 'two', @buffer.next_line
    assert_nil @buffer.next_line
  end

  def test_joins_a_line_split_across_chunks
    @buffer << '{"a"'
    @buffer << ":1}\n"
    assert_equal '{"a":1}', @buffer.next_line
  end

  def test_strips_a_trailing_carriage_return
    @buffer << "x\r\n"
    assert_equal 'x', @buffer.next_line
  end

  def test_returns_utf8_strings
    @buffer << "café\n"
    line = @buffer.next_line
    assert_equal Encoding::UTF_8, line.encoding
    assert_equal 'café', line
  end

  def test_a_line_of_exactly_the_limit_including_newline_is_accepted
    @buffer << "#{'x' * 15}\n"
    assert_equal 'x' * 15, @buffer.next_line
  end

  def test_refuses_an_unterminated_buffer_at_the_limit
    @buffer << ('x' * 16)
    assert_raises(ArchitecturalMcp::BridgeError) { @buffer.next_line }
  end

  def test_refuses_a_terminated_line_over_the_limit
    @buffer << "#{'x' * 16}\n"
    error = assert_raises(ArchitecturalMcp::BridgeError) { @buffer.next_line }
    assert_equal 'message_too_large', error.code
  end

  def test_default_limit_is_four_mebibytes
    assert_equal 4 * 1024 * 1024, ArchitecturalMcp::Protocol::MAX_MESSAGE_BYTES
    buffer = ArchitecturalMcp::Protocol::LineBuffer.new
    buffer << ('x' * (4 * 1024 * 1024))
    assert_raises(ArchitecturalMcp::BridgeError) { buffer.next_line }
  end
end
