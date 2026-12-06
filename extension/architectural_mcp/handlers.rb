# frozen_string_literal: true

require_relative 'handlers/sketchup_model_info'
require_relative 'handlers/sketchup_list_scenes'

module ArchitecturalMcp
  # Registers every tool handler on a MethodRegistry. Future handler files are required here.
  module Handlers
    def self.register_all(registry, model_provider: SketchupModelInfo::DEFAULT_MODEL_PROVIDER)
      SketchupModelInfo.register(registry, model_provider: model_provider)
      SketchupListScenes.register(registry, model_provider: model_provider)
    end
  end
end
