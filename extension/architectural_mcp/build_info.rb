# frozen_string_literal: true

require 'json'
require_relative 'version'

module ArchitecturalMcp
  # Build metadata of the installed extension. The optional generated file build_info.json
  # (written by scripts/build_rbz.py and scripts/windows/install-dev.ps1, git-ignored) holds
  # {"version", "commit", "dirty", "built_at"}. When it is missing or invalid, the info falls
  # back to VERSION and commit 'unknown'.
  module BuildInfo
    FILE_NAME = 'build_info.json'
    UNKNOWN = 'unknown'

    Info = Struct.new(:version, :commit, :dirty, :built_at)

    def self.default_path
      File.join(__dir__, FILE_NAME)
    end

    def self.load(path = default_path)
      data = JSON.parse(File.read(path, encoding: 'UTF-8'))
      return fallback unless data.is_a?(Hash)

      Info.new(string_or(data['version'], VERSION), string_or(data['commit'], UNKNOWN),
               data['dirty'] == true, data['built_at'].is_a?(String) ? data['built_at'] : nil)
    rescue SystemCallError, JSON::ParserError, EncodingError
      fallback
    end

    def self.fallback
      Info.new(VERSION, UNKNOWN, false, nil)
    end

    def self.string_or(value, default)
      value.is_a?(String) && !value.empty? ? value : default
    end
  end
end
