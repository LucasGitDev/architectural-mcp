# frozen_string_literal: true

require_relative 'test_helper'
require 'architectural_mcp/handlers'

# sketchup.list_tags: tag fields, folder paths, registration flags and dispatch.
class SketchupTagsTest < Minitest::Test
  Tags = ArchitecturalMcp::Handlers::SketchupTags

  def setup
    Sketchup.reset!
    @model = Sketchup::FakeModel.new
  end

  def layer(name, **)
    Sketchup::FakeLayer.new(name: name, **)
  end

  def folder(name, parent = nil)
    Sketchup::FakeLayerFolder.new(name: name, folder: parent)
  end

  def use_layers(*layers)
    @model.layers = Sketchup::FakeLayers.new(layers)
  end

  def registry_with_tags(model_provider: -> { @model })
    registry = ArchitecturalMcp::MethodRegistry.new
    ArchitecturalMcp::Handlers.register_all(registry, model_provider: model_provider)
    registry
  end

  def test_tags_report_name_visibility_and_null_folder_at_the_top_level
    use_layers(layer('Walls'), layer('Furniture', visible: false))
    assert_equal [{ 'name' => 'Walls', 'visible' => true, 'folder' => nil },
                  { 'name' => 'Furniture', 'visible' => false, 'folder' => nil }],
                 Tags.call(@model)['tags']
  end

  def test_empty_model_has_no_tags
    assert_equal({ 'tags' => [] }, Tags.call(@model))
  end

  def test_tag_in_a_folder_reports_the_folder_name
    use_layers(layer('Dimensions', folder: folder('Annotation')))
    assert_equal 'Annotation', Tags.call(@model)['tags'].first['folder']
  end

  def test_nested_folders_are_reported_as_a_path_from_the_outermost_folder
    site = folder('Site')
    building = folder('Building', site)
    use_layers(layer('Trees', folder: folder('Planting', building)))
    assert_equal 'Site/Building/Planting', Tags.call(@model)['tags'].first['folder']
  end

  def test_tags_keep_model_order
    use_layers(layer('B'), layer('A'), layer('C'))
    names = Tags.call(@model)['tags'].map { |t| t['name'] }
    assert_equal %w[B A C], names
  end

  def test_registration_flags_are_read_only_and_idempotent
    entry = registry_with_tags.fetch(Tags::METHOD)
    assert_equal 'sketchup.list_tags', Tags::METHOD
    assert_equal true, entry.idempotent
    assert_equal false, entry.modifies_model
    assert_equal false, entry.writes_files
    assert_equal false, entry.destructive
  end

  def test_dispatch_returns_the_tags_for_an_authenticated_session
    use_layers(layer('Walls'))
    dispatcher, session = build_dispatcher(registry: registry_with_tags)
    response = reply(dispatcher.handle_line(session, line({ 'id' => 'lt-1', 'method' => 'sketchup.list_tags' })))

    assert_equal 'lt-1', response['id']
    assert_equal 'Walls', response.dig('result', 'tags', 0, 'name')
    refute response['result'].key?('operation')
    assert_empty @model.calls
  end

  def test_dispatch_refuses_the_method_before_the_handshake
    dispatcher, session = build_dispatcher(registry: registry_with_tags, authenticated: false)
    response = reply(dispatcher.handle_line(session, line({ 'id' => 'x', 'method' => 'sketchup.list_tags' })))
    assert_equal 'auth_required', response.dig('error', 'code')
  end
end
