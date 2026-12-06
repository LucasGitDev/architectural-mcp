# frozen_string_literal: true

require_relative 'test_helper'
require 'tmpdir'
require 'architectural_mcp/build_info'

# BuildInfo.load reads build_info.json and falls back when it is missing or invalid.
class BuildInfoTest < Minitest::Test
  def with_file(content)
    Dir.mktmpdir do |dir|
      path = File.join(dir, 'build_info.json')
      File.write(path, content) unless content.nil?
      yield path
    end
  end

  def test_reads_a_valid_file
    json = '{"version":"9.9.9","commit":"abc1234","dirty":true,"built_at":"2026-12-06T12:00:00Z"}'
    with_file(json) do |path|
      info = ArchitecturalMcp::BuildInfo.load(path)
      assert_equal '9.9.9', info.version
      assert_equal 'abc1234', info.commit
      assert info.dirty
      assert_equal '2026-12-06T12:00:00Z', info.built_at
    end
  end

  def test_missing_file_falls_back
    with_file(nil) do |path|
      info = ArchitecturalMcp::BuildInfo.load(path)
      assert_equal ArchitecturalMcp::VERSION, info.version
      assert_equal 'unknown', info.commit
      refute info.dirty
    end
  end

  def test_invalid_json_or_shape_falls_back
    ['not json', '[1,2]', '{"commit":5}'].each do |content|
      with_file(content) do |path|
        assert_equal 'unknown', ArchitecturalMcp::BuildInfo.load(path).commit
      end
    end
  end

  def test_handshake_reports_the_build_commit
    build_info = ArchitecturalMcp::BuildInfo::Info.new('0.1.0', 'abc1234', false, nil)
    handshake = ArchitecturalMcp::Handshake.new(token: BridgeTestSupport::TOKEN, config: config_with,
                                                registry: ArchitecturalMcp::MethodRegistry.new,
                                                build_info: build_info)
    assert_equal 'abc1234', handshake.send(:result)['extension_commit']
  end

  include BridgeTestSupport
end
