# frozen_string_literal: true

require_relative 'test_helper'
require 'architectural_mcp/handlers'

# sketchup.get_model_info: the handler, its registration flags and dispatch end to end.
class SketchupModelInfoTest < Minitest::Test
  Info = ArchitecturalMcp::Handlers::SketchupModelInfo
  Point = Geom::Point3d

  def setup
    Sketchup.reset!
    @model = Sketchup::FakeModel.new
  end

  def saved_model
    @model.path = 'C:/Projects/house.skp'
    @model.title = 'house'
    @model.bounds = Geom::BoundingBox.new(Point.new(0, 0, 0), Point.new(120, 240, 0))
    @model.entities = Sketchup::FakeCollection.new(42)
    @model.pages = Sketchup::FakeCollection.new(3)
    @model.layers = Sketchup::FakeCollection.new(5)
    @model
  end

  def info(model = @model)
    Info.call(model)
  end

  def registry_with_info(model_provider: -> { @model })
    registry = ArchitecturalMcp::MethodRegistry.new
    ArchitecturalMcp::Handlers.register_all(registry, model_provider: model_provider)
    registry
  end

  def test_saved_unmodified_model_reports_path_and_counts
    result = info(saved_model)
    assert_equal 'C:/Projects/house.skp', result['path']
    assert_equal 'house', result['title']
    assert_equal false, result['modified']
    assert_equal({ 'entities' => 42, 'scenes' => 3, 'tags' => 5 }, result.slice('entities', 'scenes', 'tags'))
    assert_equal '25.0.0', result['sketchup_version']
  end

  def test_unsaved_model_reports_an_empty_path_explicitly
    @model.modified = true
    result = info
    assert_equal '', result['path']
    assert_equal '', result['title']
    assert_equal true, result['modified']
  end

  def test_modified_saved_model_reports_modified_true_with_its_path
    saved_model.modified = true
    result = info
    assert_equal 'C:/Projects/house.skp', result['path']
    assert_equal true, result['modified']
  end

  def test_empty_model_has_null_bounds
    result = info
    assert_nil result['bounds_m']
    assert_equal 0, result['entities']
  end

  def test_bounds_are_converted_from_inches_to_metres
    @model.bounds = Geom::BoundingBox.new(Point.new(-100, 0, 0), Point.new(100, 39.37007874, 10))
    result = info
    assert_equal({ 'x' => -2.54, 'y' => 0.0, 'z' => 0.0 }, result['bounds_m']['min'])
    assert_equal({ 'x' => 2.54, 'y' => 1.0, 'z' => 0.254 }, result['bounds_m']['max'])
  end

  def test_length_unit_codes_map_to_names
    expected = { 0 => 'inches', 1 => 'feet', 2 => 'millimeters', 3 => 'centimeters',
                 4 => 'meters', 5 => 'yards' }
    expected.each do |code, name|
      @model.options['UnitsOptions']['LengthUnit'] = code
      assert_equal name, info['length_unit'], "LengthUnit #{code}"
    end
  end

  def test_unknown_length_unit_code_is_reported_as_unknown
    @model.options['UnitsOptions']['LengthUnit'] = 99
    assert_equal 'unknown', info['length_unit']
  end

  def test_length_precision_is_passed_through
    @model.options['UnitsOptions']['LengthPrecision'] = 2
    assert_equal 2, info['length_precision']
  end

  def test_registration_flags_are_read_only_and_idempotent
    entry = registry_with_info.fetch(Info::METHOD)
    assert_equal true, entry.idempotent
    assert_equal false, entry.modifies_model
    assert_equal false, entry.writes_files
    assert_equal false, entry.destructive
  end

  def test_register_all_registers_the_method_name
    assert_equal %w[sketchup.get_model_info sketchup.list_scenes sketchup.list_tags
                    sketchup.get_selection sketchup.get_entity],
                 registry_with_info.names
  end

  def test_dispatch_returns_the_hash_for_an_authenticated_session
    registry = registry_with_info(model_provider: -> { saved_model })
    dispatcher, session = build_dispatcher(registry: registry)
    request = { 'id' => 'mi-1', 'method' => 'sketchup.get_model_info' }
    response = reply(dispatcher.handle_line(session, line(request)))

    assert_equal 'mi-1', response['id']
    assert_equal 'C:/Projects/house.skp', response.dig('result', 'path')
    assert_equal 'meters', response.dig('result', 'length_unit')
    assert_equal 42, response.dig('result', 'entities')
    refute response['result'].key?('operation')
    assert_empty @model.calls
  end

  def test_dispatch_refuses_the_method_before_the_handshake
    dispatcher, session = build_dispatcher(registry: registry_with_info, authenticated: false)
    response = reply(dispatcher.handle_line(session, line({ 'id' => 'x', 'method' => 'sketchup.get_model_info' })))
    assert_equal 'auth_required', response.dig('error', 'code')
  end
end
