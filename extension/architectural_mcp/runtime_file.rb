# frozen_string_literal: true

require 'json'
require 'fileutils'
require 'time'

module ArchitecturalMcp
  # bridge.json: how the Python server finds and authenticates to the bridge
  # (docs/architecture/bridge-protocol.md, section 11.2).
  #
  # UNVERIFIED: the per-user default ACL of %LOCALAPPDATA% is assumed to keep the token private
  # to the current Windows user. Checked in the Windows validation pack.
  class RuntimeFile
    attr_reader :path

    def initialize(path)
      raise ArgumentError, 'runtime file path is required' if path.nil? || path.empty?

      @path = path
    end

    # Writes the file atomically: a temp file in the same directory, then a rename.
    def write(port:, token:, protocol_version:, pid: Process.pid, now: Time.now.utc)
      FileUtils.mkdir_p(File.dirname(@path))
      temp = "#{@path}.#{pid}.tmp"
      payload = { 'protocol_version' => protocol_version, 'port' => port, 'token' => token,
                  'pid' => pid, 'started_at' => now.iso8601 }
      File.write(temp, JSON.generate(payload), encoding: 'UTF-8')
      File.rename(temp, @path)
      @path
    ensure
      FileUtils.rm_f(temp) if temp && File.exist?(temp)
    end

    # Deletes the file only if it still belongs to this process, so a newer SketchUp instance's
    # file is never removed.
    def delete(pid: Process.pid)
      return unless File.exist?(@path)

      owner = JSON.parse(File.read(@path, encoding: 'UTF-8'))['pid']
      FileUtils.rm_f(@path) if owner == pid
    rescue JSON::ParserError, SystemCallError
      nil
    end
  end
end
