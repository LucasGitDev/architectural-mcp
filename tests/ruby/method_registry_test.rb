# frozen_string_literal: true

require_relative 'test_helper'

# Registration, namespace validation and flag rules.
class MethodRegistryTest < Minitest::Test
  FLAGS = { idempotent: true, modifies_model: false, writes_files: false, destructive: false }.freeze

  def setup
    @registry = ArchitecturalMcp::MethodRegistry.new
  end

  def register(name, **overrides, &block)
    @registry.register(name, **FLAGS, **overrides, &block || proc { {} })
  end

  def test_registers_and_fetches_entries
    register('sketchup.list_scenes') { |_params, _model| { 'scenes' => [] } }
    entry = @registry.fetch('sketchup.list_scenes')
    assert_equal 'sketchup.list_scenes', entry.name
    assert entry.idempotent
    assert_equal({ 'scenes' => [] }, entry.handler.call({}, nil))
  end

  def test_names_keep_registration_order
    register('sketchup.b')
    register('layout.a')
    assert_equal %w[sketchup.b layout.a], @registry.names
  end

  def test_fetch_returns_nil_for_unknown_names
    assert_nil @registry.fetch('sketchup.nope')
  end

  def test_each_allowed_namespace_is_accepted
    %w[bridge.x sketchup.list_scenes layout.export_pdf eval.ruby].each { |name| register(name) }
    assert_equal 4, @registry.names.size
  end

  def test_names_outside_the_namespaces_are_rejected
    ['ping', 'other.thing', 'sketchup.', 'sketchup.Upper', 'sketchup.a-b', 'sketchup.a.b', 42].each do |bad|
      error = assert_raises(ArgumentError, bad.inspect) { register(bad) }
      assert_match(/must match/, error.message)
    end
  end

  def test_reserved_bridge_methods_cannot_be_registered
    assert_raises(ArgumentError) { register('bridge.hello') }
    assert_raises(ArgumentError) { register('bridge.ping') }
  end

  def test_duplicate_names_are_rejected
    register('sketchup.a')
    assert_raises(ArgumentError) { register('sketchup.a') }
  end

  def test_a_handler_block_is_required
    assert_raises(ArgumentError) do
      @registry.register('sketchup.a', **FLAGS)
    end
  end

  def test_flags_must_be_booleans
    assert_raises(ArgumentError) { register('sketchup.a', destructive: nil) }
    assert_raises(ArgumentError) { register('sketchup.b', idempotent: 'yes') }
  end

  def test_all_flags_are_required_keywords
    assert_raises(ArgumentError) do
      @registry.register('sketchup.a') { {} }
    end
  end
end
