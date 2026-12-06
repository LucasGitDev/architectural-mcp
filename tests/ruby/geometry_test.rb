# frozen_string_literal: true

require_relative 'test_helper'
require 'architectural_mcp/handlers'

# Shared metres conversion used by the handlers that report positions.
class GeometryTest < Minitest::Test
  Geometry = ArchitecturalMcp::Handlers::Geometry
  Point = Geom::Point3d

  def test_to_m_converts_inches_and_rounds_to_six_decimals
    assert_in_delta 2.54, Geometry.to_m(100), 1e-12
    assert_equal 1.0, Geometry.to_m(39.37007874)
  end

  def test_point_m_returns_xyz_in_metres
    assert_equal({ 'x' => 0.0254, 'y' => 0.0, 'z' => -0.0254 },
                 Geometry.point_m(Point.new(1, 0, -1)))
  end

  def test_bounds_m_is_null_for_an_empty_box
    assert_nil Geometry.bounds_m(Geom::BoundingBox.new)
  end

  def test_bounds_m_converts_both_corners
    box = Geom::BoundingBox.new(Point.new(0, 0, 0), Point.new(100, 0, 0))
    assert_equal({ 'min' => { 'x' => 0.0, 'y' => 0.0, 'z' => 0.0 },
                   'max' => { 'x' => 2.54, 'y' => 0.0, 'z' => 0.0 } },
                 Geometry.bounds_m(box))
  end
end
