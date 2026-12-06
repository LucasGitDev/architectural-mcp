# frozen_string_literal: true

require_relative 'geometry'

module ArchitecturalMcp
  module Handlers
    # Summary of one SketchUp entity, shared by sketchup.get_selection and sketchup.get_entity.
    # Read-only. Entities are identified by persistent_id, which survives save and reopen.
    #
    # Official API used (ruby.sketchup.com, checked against the docs):
    # - Sketchup::Entity#persistent_id (Integer): https://ruby.sketchup.com/Sketchup/Entity.html
    # - Sketchup::Entity#typename (String, e.g. "Group"): https://ruby.sketchup.com/Sketchup/Entity.html
    # - Sketchup::Drawingelement#layer (Sketchup::Layer, the tag):
    #   https://ruby.sketchup.com/Sketchup/Drawingelement.html
    #   UNVERIFIED: the docs do not say whether layer can be nil; the tag is null in that case.
    # - Sketchup::Drawingelement#bounds (Geom::BoundingBox): https://ruby.sketchup.com/Sketchup/Drawingelement.html
    # - Sketchup::Drawingelement#material (Sketchup::Material): https://ruby.sketchup.com/Sketchup/Drawingelement.html
    #   UNVERIFIED: the docs do not say whether material returns nil when no material is applied.
    # - Sketchup::Layer#name: https://ruby.sketchup.com/Sketchup/Layer.html
    # - Sketchup::Material#name, #display_name: https://ruby.sketchup.com/Sketchup/Material.html
    # - Sketchup::ComponentInstance#definition: https://ruby.sketchup.com/Sketchup/ComponentInstance.html
    # - Sketchup::Group#definition: https://ruby.sketchup.com/Sketchup/Group.html
    # - Sketchup::ComponentDefinition#name: https://ruby.sketchup.com/Sketchup/ComponentDefinition.html
    # - Drawingelement subclass check (Group and ComponentInstance inherit Drawingelement):
    #   UNVERIFIED: the Drawingelement page was not checked for the subclass list.
    # - Entity#name: UNVERIFIED: the Entity page does not document #name, so it is read only when
    #   the entity responds to it.
    module EntitySummary
      def self.call(entity)
        {
          'persistent_id' => entity.persistent_id,
          'type' => entity.typename,
          'name' => name_of(entity),
          'tag' => tag_of(entity),
          'bounds_m' => bounds_of(entity)
        }
      end

      # Definition name for component instances and groups, null for other entities.
      def self.definition_name(entity)
        return nil unless group_or_instance?(entity)

        entity.definition&.name
      end

      # Material name of a drawing element, or null when it has none.
      def self.material_name(entity)
        return nil unless entity.is_a?(Sketchup::Drawingelement)
        return nil if entity.material.nil?

        entity.material.name
      end

      def self.group_or_instance?(entity)
        entity.is_a?(Sketchup::ComponentInstance) || entity.is_a?(Sketchup::Group)
      end

      def self.name_of(entity)
        entity.respond_to?(:name) ? entity.name : nil
      end

      def self.tag_of(entity)
        return nil unless entity.is_a?(Sketchup::Drawingelement)

        entity.layer&.name
      end

      def self.bounds_of(entity)
        return nil unless entity.is_a?(Sketchup::Drawingelement)

        Geometry.bounds_m(entity.bounds)
      end

      private_class_method :group_or_instance?, :name_of, :tag_of, :bounds_of
    end
  end
end
