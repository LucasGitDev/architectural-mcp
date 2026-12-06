# frozen_string_literal: true

# Runs the extension's BridgeServer outside SketchUp for protocol compatibility tests
# (tests/python/test_ruby_bridge_compat.py). A plain loop stands in for UI.start_timer, and a
# fake model stands in for Sketchup.active_model. Writes bridge.json under ARCHMCP_CONFIG_DIR.
#
# Usage: ARCHMCP_CONFIG_DIR=<dir> ruby tests/integration/ruby_bridge_runner.rb
# Stops when stdin closes.

$LOAD_PATH.unshift(File.expand_path('../../extension', __dir__))
require 'architectural_mcp/config'
require 'architectural_mcp/method_registry'
require 'architectural_mcp/runtime_file'
require 'architectural_mcp/bridge_server'

# Test doubles for running the bridge outside SketchUp.
module RunnerSupport
  # Calls the tick block from a plain loop.
  class LoopTimer
    attr_reader :block

    def start(_seconds, &block)
      @block = block
      :loop
    end

    def stop(_id)
      @block = nil
    end
  end

  # Accepts undo-step calls like Sketchup::Model.
  class RunnerModel
    def start_operation(_name, _disable_ui); end
    def commit_operation; end
    def abort_operation; end
  end
end

registry = ArchitecturalMcp::MethodRegistry.new
registry.register('sketchup.test_echo', idempotent: true, modifies_model: false,
                                        writes_files: false, destructive: false) do |params, _model|
  { 'echo' => params }
end
registry.register('sketchup.test_delete', idempotent: false, modifies_model: true,
                                          writes_files: false, destructive: true) do |params, _model|
  { 'deleted' => params['id'] }
end

config = ArchitecturalMcp::Config.load
runtime = ArchitecturalMcp::RuntimeFile.new(ArchitecturalMcp::Config.runtime_file_path)
timer = RunnerSupport::LoopTimer.new
server = ArchitecturalMcp::BridgeServer.new(
  registry: registry, config: config, timer: timer, runtime_file: runtime,
  dispatcher_hooks: { model_provider: -> { RunnerSupport::RunnerModel.new } }
)
server.start
warn "runner listening on #{server.port}"

stdin_closed = false
watcher = Thread.new do
  $stdin.read
  stdin_closed = true
end
until stdin_closed
  timer.block&.call
  sleep 0.01
end
server.stop
watcher.join
