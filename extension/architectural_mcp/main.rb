# frozen_string_literal: true

# Entry point of the extension code, loaded by the SketchupExtension in architectural_mcp.rb.
#
# On load it reads config.json, starts the bridge server (loopback only, token in bridge.json)
# and adds Extensions > Architectural MCP > Start bridge / Stop bridge / Bridge status.
#
# UNVERIFIED (Windows validation pack): menu placement under Extensions, auto-start on load,
# console output through puts, bridge.json under %LOCALAPPDATA%\ArchitecturalMCP.
require_relative 'version'
require_relative 'build_info'
require_relative 'errors'
require_relative 'protocol'
require_relative 'config'
require_relative 'method_registry'
require_relative 'handlers'
require_relative 'dispatcher'
require_relative 'runtime_file'
require_relative 'bridge_server'
require_relative 'ui_timer'

# Namespace of the extension.
module ArchitecturalMcp
  LOG_PREFIX = 'Architectural MCP'

  # Tool handlers register here (sketchup.*, layout.*, eval.* in later tasks).
  def self.registry
    @registry ||= MethodRegistry.new.tap { |registry| Handlers.register_all(registry) }
  end

  def self.log(level, message)
    puts "#{LOG_PREFIX} [#{level}] #{message}"
  end

  def self.bridge
    @bridge ||= build_bridge
  end

  def self.build_bridge
    config = Config.load
    log(:warning, "config.json ignored: #{config.error}") if config.error
    log(:warning, 'eval_ruby is ENABLED by local configuration') if config.eval_ruby_enabled
    path = Config.runtime_file_path
    raise 'cannot resolve the runtime directory (LOCALAPPDATA is not set)' if path.nil?

    BridgeServer.new(registry: registry, config: config, timer: UiTimer.new,
                     runtime_file: RuntimeFile.new(path), logger: method(:log))
  end

  def self.start_bridge
    return log(:info, "bridge already running on port #{bridge.port}") if bridge.running?

    bridge.start
  rescue StandardError => e
    @bridge = nil
    log(:error, "bridge failed to start: #{e.class}: #{e.message}")
  end

  def self.stop_bridge
    @bridge&.stop
    @bridge = nil
  end

  def self.bridge_status
    state = @bridge&.running? ? "running on 127.0.0.1:#{@bridge.port}" : 'stopped'
    info = BuildInfo.load
    log(:info, "version #{VERSION}, commit #{info.commit}#{' (dirty)' if info.dirty}, bridge #{state}")
  end

  def self.add_menu
    menu = UI.menu('Extensions').add_submenu('Architectural MCP')
    menu.add_item('Start bridge') { start_bridge }
    menu.add_item('Stop bridge') { stop_bridge }
    menu.add_item('Bridge status') { bridge_status }
  end

  # Removes bridge.json when SketchUp quits. UNVERIFIED: AppObserver#onQuit runs on quit.
  def self.watch_quit
    observer = Object.new
    def observer.onQuit # rubocop:disable Naming/MethodName -- SketchUp observer callback name
      ArchitecturalMcp.stop_bridge
    end
    Sketchup.add_observer(observer)
  end

  if defined?(UI) && !file_loaded?(__FILE__)
    add_menu
    watch_quit
    start_bridge
    file_loaded(__FILE__)
  end
end
