# frozen_string_literal: true

require_relative '../errors'
require_relative 'entity_summary'

module ArchitecturalMcp
  module Handlers
    # `sketchup.get_selection` and `sketchup.get_entity`: read-only inspection of the selection and
    # of one entity by persistent_id. The server never changes the model (ADR 0002).
    #
    # Official API used (ruby.sketchup.com, checked against the docs):
    # - Sketchup.active_model: https://ruby.sketchup.com/Sketchup.html
    # - Sketchup::Model#selection (Sketchup::Selection): https://ruby.sketchup.com/Sketchup/Model.html
    # - Sketchup::Model#find_entity_by_persistent_id (returns the Entity, or nil when none is found):
    #   https://ruby.sketchup.com/Sketchup/Model.html
    # - Sketchup::Selection#each, #size, #length (Drawingelements; each returns nil):
    #   https://ruby.sketchup.com/Sketchup/Selection.html
    # - Sketchup::Entity#persistent_id: https://ruby.sketchup.com/Sketchup/Entity.html
    # - Entity summary fields: see entity_summary.rb (same cited APIs)
    module SketchupSelection
      SELECTION_METHOD = 'sketchup.get_selection'
      ENTITY_METHOD = 'sketchup.get_entity'
      DEFAULT_MODEL_PROVIDER = -> { Sketchup.active_model }

      # The selection result is capped so one response stays small. `truncated` tells the agent
      # that more entities are selected than were returned.
      MAX_ENTITIES = 500

      # flags: idempotent, reads only, writes no files, not destructive. The handler gets its
      # model from `model_provider` because the dispatcher passes nil to non-modifying handlers.
      def self.register(registry, model_provider: DEFAULT_MODEL_PROVIDER)
        read_only = { idempotent: true, modifies_model: false, writes_files: false, destructive: false }
        registry.register(SELECTION_METHOD, **read_only) do |_params, _model|
          SketchupSelection.selection(model_provider.call)
        end
        registry.register(ENTITY_METHOD, **read_only) do |params, _model|
          SketchupSelection.entity(model_provider.call, persistent_id_param(params))
        end
      end

      def self.selection(model)
        selected = model.selection
        entities = []
        # Selection documents #each only, so the list is built by iteration and stops at the cap.
        selected.each do |entity|
          break if entities.size >= MAX_ENTITIES

          entities << EntitySummary.call(entity)
        end
        { 'count' => selected.size, 'truncated' => selected.size > MAX_ENTITIES, 'entities' => entities }
      end

      def self.entity(model, persistent_id)
        found = model.find_entity_by_persistent_id(persistent_id)
        if found.nil?
          raise BridgeError.new(Errors::NOT_FOUND, "No entity has persistent_id #{persistent_id}.",
                                data: { 'persistent_id' => persistent_id })
        end

        EntitySummary.call(found).merge(
          'definition_name' => EntitySummary.definition_name(found),
          'material' => EntitySummary.material_name(found)
        )
      end

      # A positive integer, as SketchUp persistent ids are. Anything else is refused before the
      # model is read.
      def self.persistent_id_param(params)
        id = params['persistent_id']
        return id if id.is_a?(Integer) && id.positive?

        raise BridgeError.new(Errors::INVALID_PARAMS, 'persistent_id must be a positive integer.',
                              data: { 'persistent_id' => id })
      end
    end
  end
end
