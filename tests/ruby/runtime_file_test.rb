# frozen_string_literal: true

require_relative 'test_helper'
require 'tmpdir'
require 'architectural_mcp/runtime_file'

# RuntimeFile ownership rules.
class RuntimeFileTest < Minitest::Test
  def test_delete_keeps_a_file_owned_by_another_process
    Dir.mktmpdir do |dir|
      file = ArchitecturalMcp::RuntimeFile.new(File.join(dir, 'bridge.json'))
      file.write(port: 1, token: 'x', protocol_version: 1, pid: Process.pid + 1)
      file.delete
      assert File.exist?(file.path)
      assert_empty Dir.glob(File.join(dir, '*.tmp'))
    end
  end
end
