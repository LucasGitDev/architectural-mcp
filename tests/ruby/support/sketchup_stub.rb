# frozen_string_literal: true

# Minimal stand-in for the SketchUp Ruby API, covering only what the pure-Ruby code uses.
# It is not a `_test.rb` file, so the Makefile glob does not load it as a test.
# Two top-level namespaces live here because the SketchUp API defines both at the top level.
# rubocop:disable Style/OneClassPerFile

# Stand-in for the Geom module (top level in the SketchUp API).
module Geom
  # Geom::Point3d stand-in. The real x, y and z return Length values; these are plain numbers.
  Point3d = Struct.new(:x, :y, :z)

  # Stand-in for Geom::BoundingBox: empty until both corners are given.
  class BoundingBox
    attr_reader :min, :max

    def initialize(min = nil, max = nil)
      @min = min
      @max = max
    end

    def empty?
      min.nil? || max.nil?
    end
  end
end

# Stand-in for the Sketchup module.
module Sketchup
  # Stand-in for Sketchup::Entities, Sketchup::Pages and Sketchup::Layers: only the count.
  class FakeCollection
    attr_reader :size

    def initialize(size)
      @size = size
    end

    alias length size
  end

  # Stand-in for Sketchup::Pages: iterates pages in order and reports the selected one.
  class FakePages < FakeCollection
    attr_accessor :selected_page

    def initialize(pages = [], selected_page: nil)
      super(pages.size)
      @pages = pages
      @selected_page = selected_page
    end

    def each(&)
      @pages.each(&)
    end
  end

  # Stand-in for Sketchup::Layers: iterates the layers (tags) in order and reports the count.
  class FakeLayers < FakeCollection
    def initialize(layers = [])
      super(layers.size)
      @layers = layers
    end

    def each(&)
      @layers.each(&)
    end
  end

  # Stand-in for Sketchup::Layer: name, visibility and parent folder (nil at the top level).
  class FakeLayer
    attr_accessor :name, :folder
    attr_writer :visible

    def initialize(name:, visible: true, folder: nil)
      @name = name
      @visible = visible
      @folder = folder
    end

    def visible?
      @visible
    end
  end

  # Stand-in for Sketchup::LayerFolder: name and parent folder (nil at the top level).
  class FakeLayerFolder
    attr_accessor :name, :folder

    def initialize(name:, folder: nil)
      @name = name
      @folder = folder
    end
  end

  # Stand-in for Sketchup::Selection: iterates the selected entities and reports the count.
  class FakeSelection < FakeCollection
    def initialize(entities = [])
      super(entities.size)
      @entities = entities
    end

    def each(&)
      @entities.each(&)
    end
  end

  # Stand-in for Sketchup::Entity. The base class has persistent_id and typename, and no name.
  class Entity
    attr_reader :persistent_id, :typename

    def initialize(persistent_id:, typename: 'Entity')
      @persistent_id = persistent_id
      @typename = typename
    end
  end

  # Stand-in for Sketchup::Drawingelement: layer (tag), bounds and material. Bounds default to an
  # empty box and material to nil (no material).
  class Drawingelement < Entity
    attr_accessor :layer, :material
    attr_writer :bounds

    def initialize(persistent_id:, typename: 'Drawingelement', layer: nil, bounds: nil, material: nil)
      super(persistent_id: persistent_id, typename: typename)
      @layer = layer
      @bounds = bounds
      @material = material
    end

    def bounds
      @bounds || Geom::BoundingBox.new
    end
  end

  # Stand-in for Sketchup::Group: a drawing element with a name and a definition.
  class Group < Drawingelement
    attr_accessor :name, :definition

    def initialize(persistent_id:, typename: 'Group', name: nil, definition: nil, **)
      super(persistent_id: persistent_id, typename: typename, **)
      @name = name
      @definition = definition
    end
  end

  # Stand-in for Sketchup::ComponentInstance: a drawing element with a name and a definition.
  class ComponentInstance < Drawingelement
    attr_accessor :name, :definition

    def initialize(persistent_id:, typename: 'ComponentInstance', name: nil, definition: nil, **)
      super(persistent_id: persistent_id, typename: typename, **)
      @name = name
      @definition = definition
    end
  end

  # Stand-in for Sketchup::ComponentDefinition: name only.
  class FakeDefinition
    attr_accessor :name

    def initialize(name:)
      @name = name
    end
  end

  # Stand-in for Sketchup::Material: name and display_name.
  class FakeMaterial
    attr_accessor :name, :display_name

    def initialize(name:, display_name: name)
      @name = name
      @display_name = display_name
    end
  end

  # Stand-in for Geom::Vector3d: x, y, z numbers and a non-mutating normalize.
  FakeVector = Struct.new(:x, :y, :z) do
    def normalize
      length = Math.sqrt((x * x) + (y * y) + (z * z))
      FakeVector.new(x / length, y / length, z / length)
    end
  end

  # Stand-in for Sketchup::Camera. Only the reads the list scenes handler performs.
  class FakeCamera
    attr_accessor :eye, :target, :direction, :perspective

    def initialize(eye:, target:, direction:, perspective: false)
      @eye = eye
      @target = target
      @direction = direction
      @perspective = perspective
    end

    def perspective?
      @perspective
    end
  end

  # Stand-in for Sketchup::Page. Section planes are given as an array (empty = none active).
  class FakePage
    attr_accessor :name, :description, :camera, :layers, :active_section_planes
    attr_writer :use_camera, :use_section_planes

    def initialize(name:, camera:, description: '', use_camera: true, use_section_planes: false)
      @name = name
      @description = description
      @camera = camera
      @use_camera = use_camera
      @use_section_planes = use_section_planes
      @layers = nil
      @active_section_planes = []
    end

    def use_camera?
      @use_camera
    end

    def use_section_planes?
      @use_section_planes
    end
  end

  # Records the undo-step lifecycle so tests can assert on it, and holds the model fields the
  # model info, list scenes, tags and selection handlers read. Entities are looked up by
  # persistent id in `persistent_entities`, as Model#find_entity_by_persistent_id does.
  class FakeModel
    attr_accessor :path, :title, :modified, :bounds, :entities, :pages, :layers, :options,
                  :selection
    attr_reader :calls, :persistent_entities

    def initialize
      @calls = []
      @path = ''
      @title = ''
      @modified = false
      @bounds = Geom::BoundingBox.new
      @entities = FakeCollection.new(0)
      @pages = FakePages.new
      @layers = FakeLayers.new
      @selection = FakeSelection.new
      @persistent_entities = {}
      @options = { 'UnitsOptions' => { 'LengthUnit' => 4, 'LengthPrecision' => 3 } }
    end

    def modified?
      @modified
    end

    # Returns the entity with this persistent id, or nil when there is none.
    def find_entity_by_persistent_id(persistent_id)
      @persistent_entities[persistent_id]
    end

    # The second argument is positional, as in the SketchUp API. Callers always pass it.
    def start_operation(name, disable_ui)
      @calls << [:start_operation, name, disable_ui]
    end

    def commit_operation
      @calls << [:commit_operation]
    end

    def abort_operation
      @calls << [:abort_operation]
    end
  end

  class << self
    attr_accessor :version

    def active_model
      @active_model ||= FakeModel.new
    end

    def reset!
      @version = '25.0.0'
      @active_model = nil
    end
  end

  reset!
end

# rubocop:enable Style/OneClassPerFile
