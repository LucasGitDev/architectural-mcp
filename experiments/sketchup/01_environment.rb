# frozen_string_literal: true

# Experiment 1: runtime environment probe.
#
# Purpose: record the SketchUp version, the Ruby version and platform, whether the
# LayOut API is defined in the SketchUp Ruby Console, and whether the main thread
# is the calling thread. Read-only: the script does not edit the model or write files.
#
# Preconditions:
#   - SketchUp 2025 is running on Windows 11. Any model may be open.
#
# Console call (Window > Ruby Console):
#   load 'C:/archmcp-exp/repo/experiments/sketchup/01_environment.rb'
#   ArchMcpExperiments::Environment.run
#
# Observe:
#   - RESULT lines: sketchup_version, sketchup_version_number, ruby_version,
#     ruby_platform, layout_defined, layout_document_defined, send_to_layout_defined,
#     main_thread.
#   - layout_defined=true means the Layout module is loaded in this SketchUp process.
#   - No ERROR lines expected.

module ArchMcpExperiments
  # Prints environment facts about the SketchUp Ruby runtime.
  module Environment
    def self.run
      probes.each do |key, probe|
        puts "RESULT #{key}=#{step(key, &probe)}"
      end
      puts "RESULT ruby_version=#{RUBY_VERSION}"
      puts "RESULT ruby_platform=#{RUBY_PLATFORM}"
      puts "RESULT main_thread=#{Thread.current == Thread.main}"
    end

    # Each probe is a lambda so that one failing probe does not stop the others.
    def self.probes
      {
        'sketchup_version' => -> { Sketchup.version },
        'sketchup_version_number' => -> { Sketchup.version_number },
        'layout_defined' => -> { defined?(Layout) ? true : false },
        'layout_document_defined' => -> { defined?(Layout::Document) ? true : false },
        'send_to_layout_defined' => -> { Sketchup.respond_to?(:send_to_layout) }
      }
    end

    # Runs one probe. On failure it prints an ERROR line and returns nil,
    # so the remaining probes still run.
    def self.step(name)
      yield
    rescue StandardError => e
      puts "ERROR step=#{name} class=#{e.class} message=#{e.message.tr("\n", ' ')}"
      nil
    end
  end
end
