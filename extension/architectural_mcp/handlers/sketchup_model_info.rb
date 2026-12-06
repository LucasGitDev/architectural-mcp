# frozen_string_literal: true

require_relative 'geometry'

module ArchitecturalMcp
  module Handlers
    # `sketchup.get_model_info`: read-only summary of the active SketchUp model.
    #
    # The agent uses it to check that the model is saved before it creates LayOut viewports,
    # which reference the .skp file. The server never saves the model (ADR 0002, section 4).
    #
    # Official API used (ruby.sketchup.com, checked against the docs):
    # - Sketchup.active_model: https://ruby.sketchup.com/Sketchup.html
    # - Sketchup::Model#path, #title, #modified?, #bounds, #entities, #pages, #layers, #options:
    #   https://ruby.sketchup.com/Sketchup/Model.html
    # - Geom::BoundingBox#empty?, #min, #max: https://ruby.sketchup.com/Geom/BoundingBox.html
    # - Sketchup::Entities#size: https://ruby.sketchup.com/Sketchup/Entities.html
    # - Sketchup::Pages#size: https://ruby.sketchup.com/Sketchup/Pages.html
    # - Sketchup::Layers#size (Layers is the tags collection): https://ruby.sketchup.com/Sketchup/Layers.html
    # - Sketchup::OptionsProvider#[] (UnitsOptions): https://ruby.sketchup.com/Sketchup/OptionsProvider.html
    # - Sketchup.version: https://ruby.sketchup.com/Sketchup.html
    # - Length to metres and bounds: see geometry.rb (same cited APIs)
    module SketchupModelInfo
      METHOD = 'sketchup.get_model_info'
      DEFAULT_MODEL_PROVIDER = -> { Sketchup.active_model }

      # UNVERIFIED: the official docs do not list the integer values of UnitsOptions 'LengthUnit'
      # (https://ruby.sketchup.com/Sketchup/OptionsProvider.html mentions only the key names).
      # This mapping follows the order of the SketchUp Units preferences. Confirm in the
      # Windows validation pack before relying on it.
      LENGTH_UNITS = {
        0 => 'inches',
        1 => 'feet',
        2 => 'millimeters',
        3 => 'centimeters',
        4 => 'meters',
        5 => 'yards'
      }.freeze

      # flags: idempotent, reads only, writes no files, not destructive. The handler gets its
      # model from `model_provider` because the dispatcher passes nil to non-modifying handlers.
      def self.register(registry, model_provider: DEFAULT_MODEL_PROVIDER)
        registry.register(METHOD, idempotent: true, modifies_model: false, writes_files: false,
                                  destructive: false) do |_params, _model|
          SketchupModelInfo.call(model_provider.call)
        end
      end

      def self.call(model)
        {
          **identity(model),
          **units(model),
          'bounds_m' => Geometry.bounds_m(model.bounds),
          **counts(model),
          'sketchup_version' => Sketchup.version
        }
      end

      def self.identity(model)
        { 'path' => model.path, 'title' => model.title, 'modified' => model.modified? }
      end

      def self.units(model)
        { 'length_unit' => length_unit_name(units_option(model, 'LengthUnit')),
          'length_precision' => units_option(model, 'LengthPrecision') }
      end

      def self.counts(model)
        { 'entities' => model.entities.size, 'scenes' => model.pages.size,
          'tags' => model.layers.size }
      end

      def self.units_option(model, key)
        model.options['UnitsOptions'][key]
      end

      def self.length_unit_name(code)
        LENGTH_UNITS.fetch(code, 'unknown')
      end

      private_class_method :identity, :units, :counts, :units_option, :length_unit_name
    end
  end
end
