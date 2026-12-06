# frozen_string_literal: true

# Loader for the Architectural MCP SketchUp extension. This file is the root of the .rbz; the
# extension code lives in the architectural_mcp/ folder next to it.

require 'sketchup'
require 'extensions'

# Loads the extension code once and registers it with the Extension Manager.
module ArchitecturalMcp
  unless file_loaded?(__FILE__)
    require_relative 'architectural_mcp/version'

    extension = SketchupExtension.new('Architectural MCP', 'architectural_mcp/main')
    extension.version = VERSION
    extension.creator = 'Architectural MCP contributors'
    extension.description = 'Lets AI agents drive SketchUp and LayOut to produce architectural documentation.'
    extension.copyright = '2026'
    Sketchup.register_extension(extension, true)

    file_loaded(__FILE__)
  end
end
