# frozen_string_literal: true

require_relative 'test_helper'
require 'architectural_mcp/handlers'

# sketchup.list_scenes: scene fields, indices, metres conversion, classification and dispatch.
class SketchupListScenesTest < Minitest::Test
  Scenes = ArchitecturalMcp::Handlers::SketchupListScenes
  Point = Geom::Point3d
  Vec = Sketchup::FakeVector
  Cam = Sketchup::FakeCamera
  Page = Sketchup::FakePage
  Layer = Struct.new(:name)

  def setup
    Sketchup.reset!
    @model = Sketchup::FakeModel.new
  end

  def camera(direction: Vec.new(0, 0, -1), perspective: false, eye: Point.new(0, 0, 0),
             target: Point.new(0, 0, 0))
    Cam.new(eye: eye, target: target, direction: direction, perspective: perspective)
  end

  def page(name, **options)
    Page.new(name: name, camera: options.delete(:camera) || camera, **options)
  end

  def use_pages(pages, selected: nil)
    @model.pages = Sketchup::FakePages.new(pages, selected_page: selected)
  end

  def scenes_result
    Scenes.call(@model)
  end

  def scene(result, index)
    result['scenes'].find { |s| s['index'] == index }
  end

  def kind_of(direction:, perspective: false, section: false)
    Scenes.classify(perspective: perspective, direction: Vec.new(0, 0, direction), section: section)
  end

  # --- classification table -------------------------------------------------------------------

  def test_straight_down_orthographic_is_plan
    assert_equal 'plan', kind_of(direction: -1.0)
  end

  def test_plan_with_a_section_plane_is_still_plan_by_rule_order
    assert_equal 'plan', kind_of(direction: -1.0, section: true)
  end

  def test_horizontal_orthographic_without_section_is_elevation
    assert_equal 'elevation', kind_of(direction: 0.0)
    assert_equal 'elevation', kind_of(direction: -0.005)
    assert_equal 'elevation', kind_of(direction: 0.01)
  end

  def test_horizontal_orthographic_with_section_is_section
    assert_equal 'section', kind_of(direction: 0.0, section: true)
  end

  def test_tilted_orthographic_with_section_is_section
    assert_equal 'section', kind_of(direction: -0.5, section: true)
  end

  def test_oblique_orthographic_without_section_is_other
    assert_equal 'other', kind_of(direction: -0.8)
    assert_equal 'other', kind_of(direction: -0.98)
  end

  def test_perspective_is_other_whatever_the_direction
    assert_equal 'other', kind_of(direction: -1.0, perspective: true)
    assert_equal 'other', kind_of(direction: 0.0, perspective: true)
    assert_equal 'other', kind_of(direction: 0.0, perspective: true, section: true)
  end

  def test_thresholds_are_inclusive_at_the_boundaries
    assert_equal 'plan', kind_of(direction: -0.99)
    assert_equal 'elevation', kind_of(direction: 0.01)
    assert_equal 'other', kind_of(direction: -0.989)
  end

  # --- result shape -----------------------------------------------------------------------------

  def test_indices_start_at_one_in_model_order
    use_pages([page('Plan'), page('South'), page('Section A')])
    assert_equal([1, 2, 3], scenes_result['scenes'].map { |s| s['index'] })
    assert_equal(['Plan', 'South', 'Section A'], scenes_result['scenes'].map { |s| s['name'] })
  end

  def test_empty_model_has_no_scenes_and_null_selection
    use_pages([])
    assert_equal({ 'scenes' => [], 'selected_index' => nil }, scenes_result)
  end

  def test_selected_index_is_the_one_based_index_of_the_selected_page
    pages = [page('Plan'), page('South'), page('Section A')]
    use_pages(pages, selected: pages[1])
    assert_equal 2, scenes_result['selected_index']
  end

  def test_selected_index_is_null_when_no_page_is_selected
    use_pages([page('Plan')], selected: nil)
    assert_nil scenes_result['selected_index']
  end

  def test_description_and_flags_are_reported
    use_pages([page('Plan', description: 'Ground floor', use_camera: false, use_section_planes: true)])
    entry = scene(scenes_result, 1)
    assert_equal 'Plan', entry['name']
    assert_equal 'Ground floor', entry['description']
    assert_equal false, entry['stores_camera']
    assert_equal true, entry['section_planes_saved']
    assert_equal false, entry['perspective']
  end

  def test_section_active_reflects_active_section_planes
    scene_page = page('Section A', camera: camera(direction: Vec.new(0, 1, -0.5)))
    scene_page.active_section_planes = ['plane']
    use_pages([scene_page])
    entry = scene(scenes_result, 1)
    assert_equal true, entry['section_active']
    assert_equal 'section', entry['kind']
  end

  def test_nil_active_section_planes_is_not_active
    use_pages([page('Plan')])
    assert_equal false, scene(scenes_result, 1)['section_active']
  end

  def test_hidden_tags_are_the_layer_names_of_the_page
    scene_page = page('Plan')
    scene_page.layers = [Layer.new('Furniture'), Layer.new('Dimensions')]
    use_pages([scene_page])
    assert_equal %w[Furniture Dimensions], scene(scenes_result, 1)['hidden_tags']
  end

  def test_nil_page_layers_give_empty_hidden_tags
    use_pages([page('Plan')])
    assert_equal [], scene(scenes_result, 1)['hidden_tags']
  end

  # --- camera and units -------------------------------------------------------------------------

  def test_eye_and_target_are_converted_from_inches_to_metres
    cam = camera(eye: Point.new(100, 0, 39.37007874), target: Point.new(-100, 254, 0))
    use_pages([page('Plan', camera: cam)])
    entry = scene(scenes_result, 1)
    assert_equal({ 'x' => 2.54, 'y' => 0.0, 'z' => 1.0 }, entry['camera']['eye'])
    assert_equal({ 'x' => -2.54, 'y' => 6.4516, 'z' => 0.0 }, entry['camera']['target'])
  end

  def test_direction_is_normalised_and_rounded_to_six_decimals
    cam = camera(direction: Vec.new(1, 1, 1))
    use_pages([page('Oblique', camera: cam)])
    direction = scene(scenes_result, 1)['camera']['direction']
    assert_equal({ 'x' => 0.57735, 'y' => 0.57735, 'z' => 0.57735 }, direction)
  end

  def test_perspective_flag_comes_from_the_camera
    use_pages([page('Walk', camera: camera(perspective: true, direction: Vec.new(0, 1, 0)))])
    entry = scene(scenes_result, 1)
    assert_equal true, entry['perspective']
    assert_equal 'other', entry['kind']
  end

  def test_full_plan_scene_is_classified_end_to_end
    cam = camera(direction: Vec.new(0, 0, -2), eye: Point.new(0, 0, 500), target: Point.new(0, 0, 0))
    use_pages([page('Ground floor plan', camera: cam)])
    entry = scene(scenes_result, 1)
    assert_equal 'plan', entry['kind']
    assert_equal({ 'x' => 0.0, 'y' => 0.0, 'z' => -1.0 }, entry['camera']['direction'])
    assert_equal({ 'x' => 0.0, 'y' => 0.0, 'z' => 12.7 }, entry['camera']['eye'])
  end

  # --- registration and dispatch ----------------------------------------------------------------

  def registry_with_scenes(model_provider: -> { @model })
    registry = ArchitecturalMcp::MethodRegistry.new
    ArchitecturalMcp::Handlers.register_all(registry, model_provider: model_provider)
    registry
  end

  def test_registration_flags_are_read_only_and_idempotent
    entry = registry_with_scenes.fetch(Scenes::METHOD)
    assert_equal 'sketchup.list_scenes', Scenes::METHOD
    assert_equal true, entry.idempotent
    assert_equal false, entry.modifies_model
    assert_equal false, entry.writes_files
    assert_equal false, entry.destructive
  end

  def test_dispatch_returns_scenes_for_an_authenticated_session
    scene_page = page('Plan')
    use_pages([scene_page], selected: scene_page)
    dispatcher, session = build_dispatcher(registry: registry_with_scenes)
    request = { 'id' => 'ls-1', 'method' => 'sketchup.list_scenes' }
    response = reply(dispatcher.handle_line(session, line(request)))

    assert_equal 'ls-1', response['id']
    assert_equal 1, response.dig('result', 'selected_index')
    assert_equal 'Plan', response.dig('result', 'scenes', 0, 'name')
    refute response['result'].key?('operation')
    assert_empty @model.calls
  end

  def test_dispatch_refuses_the_method_before_the_handshake
    dispatcher, session = build_dispatcher(registry: registry_with_scenes, authenticated: false)
    response = reply(dispatcher.handle_line(session, line({ 'id' => 'x', 'method' => 'sketchup.list_scenes' })))
    assert_equal 'auth_required', response.dig('error', 'code')
  end
end
