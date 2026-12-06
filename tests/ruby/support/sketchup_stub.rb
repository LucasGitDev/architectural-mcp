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

  # Records the undo-step lifecycle so tests can assert on it, and holds the model fields the
  # model info handler reads.
  class FakeModel
    attr_accessor :path, :title, :modified, :bounds, :entities, :pages, :layers, :options
    attr_reader :calls

    def initialize
      @calls = []
      @path = ''
      @title = ''
      @modified = false
      @bounds = Geom::BoundingBox.new
      @entities = FakeCollection.new(0)
      @pages = FakeCollection.new(0)
      @layers = FakeCollection.new(0)
      @options = { 'UnitsOptions' => { 'LengthUnit' => 4, 'LengthPrecision' => 3 } }
    end

    def modified?
      @modified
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
