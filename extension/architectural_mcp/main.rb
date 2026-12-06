# frozen_string_literal: true

# Entry point of the extension code, loaded by the SketchupExtension in architectural_mcp.rb.
#
# It requires only the pure-Ruby modules. It starts no socket, no timer and no menu item yet:
# the bridge server and its start are added in TASK-21.
require_relative 'version'
require_relative 'errors'
require_relative 'protocol'
require_relative 'config'
require_relative 'method_registry'
require_relative 'dispatcher'

# Namespace of the extension. The bridge start (TASK-21) and any UI wiring are added here later.
module ArchitecturalMcp
end
