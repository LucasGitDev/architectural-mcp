# frozen_string_literal: true

module ArchitecturalMcp
  module Handlers
    # `sketchup.list_tags`: read-only list of the model's tags (SketchUp layers) in model order.
    # The server never changes the model (ADR 0002).
    #
    # `folder` is the tag folder path, with folder names joined by '/' from the outermost folder
    # to the direct one, or null when the tag sits directly under the model. Tag folders need
    # SketchUp 2021.0 or later (Layer#folder page).
    #
    # Official API used (ruby.sketchup.com, checked against the docs):
    # - Sketchup.active_model: https://ruby.sketchup.com/Sketchup.html
    # - Sketchup::Model#layers: https://ruby.sketchup.com/Sketchup/Model.html
    # - Sketchup::Layers#each (iterates every layer, including those in folders), #size:
    #   https://ruby.sketchup.com/Sketchup/Layers.html
    # - Sketchup::Layer#name, #visible?, #folder (LayerFolder or nil; added in 2021.0):
    #   https://ruby.sketchup.com/Sketchup/Layer.html
    # - Sketchup::LayerFolder#name, #folder (LayerFolder or nil; added in 2021.0):
    #   https://ruby.sketchup.com/Sketchup/LayerFolder.html
    module SketchupTags
      METHOD = 'sketchup.list_tags'
      DEFAULT_MODEL_PROVIDER = -> { Sketchup.active_model }
      FOLDER_SEPARATOR = '/'

      # flags: idempotent, reads only, writes no files, not destructive. The handler gets its
      # model from `model_provider` because the dispatcher passes nil to non-modifying handlers.
      def self.register(registry, model_provider: DEFAULT_MODEL_PROVIDER)
        registry.register(METHOD, idempotent: true, modifies_model: false, writes_files: false,
                                  destructive: false) do |_params, _model|
          SketchupTags.call(model_provider.call)
        end
      end

      def self.call(model)
        tags = []
        # Layers documents #each only, so the list is built by iteration.
        model.layers.each { |layer| tags << tag(layer) } # rubocop:disable Style/MapIntoArray
        { 'tags' => tags }
      end

      def self.tag(layer)
        { 'name' => layer.name, 'visible' => layer.visible?, 'folder' => folder_path(layer.folder) }
      end

      # Walks up the folder chain and joins the names from the outermost folder down.
      def self.folder_path(folder)
        return nil if folder.nil?

        names = []
        current = folder
        while current
          names.unshift(current.name)
          current = current.folder
        end
        names.join(FOLDER_SEPARATOR)
      end

      private_class_method :tag, :folder_path
    end
  end
end
