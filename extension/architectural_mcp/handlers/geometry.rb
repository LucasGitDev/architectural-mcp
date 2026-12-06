# frozen_string_literal: true

module ArchitecturalMcp
  module Handlers
    # Shared conversion from SketchUp internal lengths to metres, used by the handlers that
    # report positions. Pure Ruby: it takes Length values (or numbers) and bounding boxes and
    # never touches the model.
    #
    # Official API used (ruby.sketchup.com, checked against the docs):
    # - Length is stored internally in inches: https://ruby.sketchup.com/Length.html
    # - Geom::Point3d#x, #y, #z (return Length): https://ruby.sketchup.com/Geom/Point3d.html
    # - Geom::BoundingBox#empty?, #min, #max: https://ruby.sketchup.com/Geom/BoundingBox.html
    module Geometry
      # Internal SketchUp length unit is the inch (https://ruby.sketchup.com/Length.html).
      INCH_TO_METER = 0.0254
      METER_DECIMALS = 6

      def self.to_m(length)
        (length.to_f * INCH_TO_METER).round(METER_DECIMALS)
      end

      def self.point_m(point)
        { 'x' => to_m(point.x), 'y' => to_m(point.y), 'z' => to_m(point.z) }
      end

      # An empty bounding box has no meaningful min or max, so it is reported as null.
      # UNVERIFIED: the docs say min/max of an empty box return undefined values, which is why
      # empty? is checked first.
      def self.bounds_m(bounds)
        return nil if bounds.empty?

        { 'min' => point_m(bounds.min), 'max' => point_m(bounds.max) }
      end
    end
  end
end
