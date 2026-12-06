# frozen_string_literal: true

require_relative 'test_helper'
require 'architectural_mcp/handlers'

# sketchup.get_selection and sketchup.get_entity: entity summaries, the 500 cap, not_found,
# invalid persistent ids, registration flags and dispatch.
class SketchupSelectionTest < Minitest::Test
  Selection = ArchitecturalMcp::Handlers::SketchupSelection
  Point = Geom::Point3d

  def setup
    Sketchup.reset!
    @model = Sketchup::FakeModel.new
  end

  def wall(pid, layer: Sketchup::FakeLayer.new(name: 'Walls'), **)
    Sketchup::Drawingelement.new(persistent_id: pid, typename: 'Face', layer: layer, **)
  end

  def instance(pid, **)
    Sketchup::ComponentInstance.new(persistent_id: pid, name: 'Chair #1', **)
  end

  def registry_with_selection(model_provider: -> { @model })
    registry = ArchitecturalMcp::MethodRegistry.new
    ArchitecturalMcp::Handlers.register_all(registry, model_provider: model_provider)
    registry
  end

  def select(*entities)
    @model.selection = Sketchup::FakeSelection.new(entities)
  end

  def entity_result(pid)
    Selection.entity(@model, pid)
  end

  def dispatch(method, params = nil, registry: registry_with_selection)
    dispatcher, session = build_dispatcher(registry: registry)
    request = { 'id' => 'sel-1', 'method' => method }
    request['params'] = params unless params.nil?
    reply(dispatcher.handle_line(session, line(request)))
  end

  # --- get_selection -------------------------------------------------------------------------

  def test_empty_selection_reports_zero_and_no_entities
    result = Selection.selection(@model)
    assert_equal({ 'count' => 0, 'truncated' => false, 'entities' => [] }, result)
  end

  def test_selection_lists_entity_summaries_in_order
    select(wall(3), instance(4))
    result = Selection.selection(@model)
    assert_equal 2, result['count']
    assert_equal false, result['truncated']
    ids = result['entities'].map { |e| e['persistent_id'] }
    assert_equal [3, 4], ids
  end

  def test_selection_is_capped_at_500_and_marked_truncated
    entities = Array.new(501) { |i| wall(i + 1) }
    select(*entities)
    result = Selection.selection(@model)
    assert_equal 501, result['count']
    assert_equal true, result['truncated']
    assert_equal 500, result['entities'].size
    assert_equal 500, result['entities'].last['persistent_id']
  end

  def test_selection_of_exactly_500_is_not_truncated
    select(*Array.new(500) { |i| wall(i + 1) })
    result = Selection.selection(@model)
    assert_equal 500, result['count']
    assert_equal false, result['truncated']
    assert_equal 500, result['entities'].size
  end

  # --- get_entity: summary fields ------------------------------------------------------------

  def test_summary_of_a_drawing_element_has_tag_bounds_and_type
    layer = Sketchup::FakeLayer.new(name: 'Walls')
    bounds = Geom::BoundingBox.new(Point.new(0, 0, 0), Point.new(100, 200, 0))
    @model.persistent_entities[9] = wall(9, layer: layer, bounds: bounds)
    result = entity_result(9)
    assert_equal 9, result['persistent_id']
    assert_equal 'Face', result['type']
    assert_equal 'Walls', result['tag']
    assert_equal({ 'min' => { 'x' => 0.0, 'y' => 0.0, 'z' => 0.0 },
                   'max' => { 'x' => 2.54, 'y' => 5.08, 'z' => 0.0 } },
                 result['bounds_m'])
  end

  def test_component_instance_reports_its_name_and_definition_name
    definition = Sketchup::FakeDefinition.new(name: 'Chair')
    @model.persistent_entities[4] = instance(4, definition: definition)
    result = entity_result(4)
    assert_equal 'Chair #1', result['name']
    assert_equal 'Chair', result['definition_name']
    assert_equal 'ComponentInstance', result['type']
  end

  def test_group_reports_its_definition_name
    definition = Sketchup::FakeDefinition.new(name: 'Slab')
    @model.persistent_entities[5] = Sketchup::Group.new(persistent_id: 5, name: 'Slab group',
                                                        definition: definition)
    result = entity_result(5)
    assert_equal 'Slab', result['definition_name']
    assert_nil result['tag']
    assert_nil result['bounds_m']
  end

  def test_entity_without_a_name_method_reports_null_name
    @model.persistent_entities[6] = Sketchup::Entity.new(persistent_id: 6, typename: 'Edge')
    result = entity_result(6)
    assert_nil result['name']
    assert_nil result['tag']
    assert_nil result['bounds_m']
    assert_nil result['definition_name']
    assert_nil result['material']
  end

  def test_material_name_is_reported_when_one_is_applied
    material = Sketchup::FakeMaterial.new(name: 'Oak')
    @model.persistent_entities[7] = wall(7, material: material)
    assert_equal 'Oak', entity_result(7)['material']
  end

  def test_material_is_null_when_none_is_applied
    @model.persistent_entities[8] = wall(8)
    assert_nil entity_result(8)['material']
  end

  def test_empty_bounds_of_a_drawing_element_are_null
    @model.persistent_entities[10] = wall(10)
    assert_nil entity_result(10)['bounds_m']
  end

  # --- get_entity: errors --------------------------------------------------------------------

  def test_missing_entity_raises_not_found_with_the_persistent_id
    error = assert_raises(ArchitecturalMcp::BridgeError) { entity_result(99) }
    assert_equal 'not_found', error.code
    assert_equal({ 'persistent_id' => 99 }, error.data)
  end

  def test_missing_entity_is_reported_as_not_found_through_the_dispatcher
    response = dispatch('sketchup.get_entity', { 'persistent_id' => 99 })
    assert_equal 'not_found', response.dig('error', 'code')
    assert_equal({ 'persistent_id' => 99 }, response.dig('error', 'data'))
    refute response.key?('result')
  end

  def test_zero_negative_float_and_string_ids_are_invalid_params
    [0, -3, 1.5, '7', true, nil].each do |bad|
      error = assert_raises(ArchitecturalMcp::BridgeError) { Selection.persistent_id_param({ 'persistent_id' => bad }) }
      assert_equal 'invalid_params', error.code, bad.inspect
    end
  end

  def test_missing_persistent_id_param_is_invalid_params_through_the_dispatcher
    response = dispatch('sketchup.get_entity', {})
    assert_equal 'invalid_params', response.dig('error', 'code')
  end

  def test_invalid_persistent_id_does_not_read_the_model
    @model.persistent_entities[0] = wall(0)
    response = dispatch('sketchup.get_entity', { 'persistent_id' => 0 })
    assert_equal 'invalid_params', response.dig('error', 'code')
    assert_empty @model.calls
  end

  # --- registration and dispatch -------------------------------------------------------------

  def test_registration_flags_are_read_only_and_idempotent
    registry = registry_with_selection
    %w[sketchup.get_selection sketchup.get_entity].each do |name|
      entry = registry.fetch(name)
      assert_equal true, entry.idempotent, name
      assert_equal false, entry.modifies_model, name
      assert_equal false, entry.writes_files, name
      assert_equal false, entry.destructive, name
    end
  end

  def test_dispatch_returns_the_selection_for_an_authenticated_session
    select(instance(12))
    response = dispatch('sketchup.get_selection')
    assert_equal 'sel-1', response['id']
    assert_equal 1, response.dig('result', 'count')
    assert_equal 12, response.dig('result', 'entities', 0, 'persistent_id')
    refute response['result'].key?('operation')
    assert_empty @model.calls
  end

  def test_dispatch_returns_the_entity_for_an_authenticated_session
    @model.persistent_entities[12] = instance(12)
    response = dispatch('sketchup.get_entity', { 'persistent_id' => 12 })
    assert_equal 12, response.dig('result', 'persistent_id')
    assert_equal 'Chair #1', response.dig('result', 'name')
  end

  def test_dispatch_refuses_the_methods_before_the_handshake
    dispatcher, session = build_dispatcher(registry: registry_with_selection, authenticated: false)
    %w[sketchup.get_selection sketchup.get_entity].each do |name|
      response = reply(dispatcher.handle_line(session, line({ 'id' => 'x', 'method' => name })))
      assert_equal 'auth_required', response.dig('error', 'code'), name
    end
  end
end
