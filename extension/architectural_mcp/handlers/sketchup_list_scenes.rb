# frozen_string_literal: true

module ArchitecturalMcp
  module Handlers
    # `sketchup.list_scenes`: read-only list of the model's scenes (Sketchup::Page) with a
    # heuristic drawing classification (`kind`). The server never changes the model (ADR 0002).
    #
    # Scene indices: `index` is 1-based and in model order. Index 0 is LayOut's default
    # "Last saved SketchUp View", which is not part of the list. The same numbers are what
    # Layout::SketchUpModel#current_scene= takes (layout-module.md sections 4 and 6), so the
    # agent can pass them as `sheets[].scene`.
    #
    # Official API used (ruby.sketchup.com, checked against the docs):
    # - Sketchup.active_model: https://ruby.sketchup.com/Sketchup.html
    # - Sketchup::Model#pages: https://ruby.sketchup.com/Sketchup/Model.html
    # - Sketchup::Pages#each, #size, #selected_page (selected_page returns a Page):
    #   https://ruby.sketchup.com/Sketchup/Pages.html
    # - Sketchup::Page#name, #description: https://ruby.sketchup.com/Sketchup/Page.html
    # - Sketchup::Page#use_camera? (the page stores the camera): https://ruby.sketchup.com/Sketchup/Page.html
    # - Sketchup::Page#camera: https://ruby.sketchup.com/Sketchup/Page.html
    #   UNVERIFIED: the docs do not say what camera a page that does not store one returns.
    # - Sketchup::Page#use_section_planes? (the page stores section planes): https://ruby.sketchup.com/Sketchup/Page.html
    # - Sketchup::Page#active_section_planes (Array<SectionPlane> or nil):
    #   https://ruby.sketchup.com/Sketchup/Page.html
    #   UNVERIFIED: the docs say only "retrieve the active section plane for the Page"; it is not
    #   confirmed whether this reflects the saved state of the page or the current model state.
    # - Sketchup::Page#layers (Array<Layer> or nil): https://ruby.sketchup.com/Sketchup/Page.html
    #   UNVERIFIED: the docs say the method "retrieves layers that don't use their default
    #   visibility on this page" and return nil when use_hidden_layers? is false. They do not say
    #   whether the returned layers are the hidden ones, so `hidden_tags` is UNVERIFIED.
    # - Sketchup::Layer#name: https://ruby.sketchup.com/Sketchup/Layer.html
    # - Sketchup::Camera#eye, #target (Geom::Point3d), #direction (Geom::Vector3d),
    #   #perspective?: https://ruby.sketchup.com/Sketchup/Camera.html
    # - Geom::Vector3d#x, #y, #z (Float), #normalize (returns a new unit vector, the receiver is
    #   unchanged): https://ruby.sketchup.com/Geom/Vector3d.html
    # - Geom::Point3d#x, #y, #z (Length, stored in inches): https://ruby.sketchup.com/Geom/Point3d.html
    # - Length is stored internally in inches: https://ruby.sketchup.com/Length.html
    # - LayOut index semantics: Layout::SketchUpModel#current_scene=, which says the model's scenes
    #   start at index 1: https://ruby.sketchup.com/Layout/SketchUpModel.html
    module SketchupListScenes
      METHOD = 'sketchup.list_scenes'
      DEFAULT_MODEL_PROVIDER = -> { Sketchup.active_model }

      INCH_TO_METER = 0.0254
      METER_DECIMALS = 6
      DIRECTION_DECIMALS = 6

      # Heuristic thresholds for `kind`. A unit vector's z component is compared against them.
      PLAN_MAX_Z = -0.99
      ELEVATION_MAX_ABS_Z = 0.01

      # flags: idempotent, reads only, writes no files, not destructive. The handler gets its
      # model from `model_provider` because the dispatcher passes nil to non-modifying handlers.
      def self.register(registry, model_provider: DEFAULT_MODEL_PROVIDER)
        registry.register(METHOD, idempotent: true, modifies_model: false, writes_files: false,
                                  destructive: false) do |_params, _model|
          SketchupListScenes.call(model_provider.call)
        end
      end

      def self.call(model)
        pages = model.pages
        page_list = []
        # Pages documents #each only (no #to_a), so the list is built by iteration.
        pages.each { |page| page_list << page } # rubocop:disable Style/MapIntoArray
        selected = pages.selected_page

        {
          'scenes' => page_list.each_with_index.map { |page, i| scene(page, i + 1) },
          'selected_index' => selected_index(page_list, selected)
        }
      end

      # Pure classification, testable without a model. `direction` is any object with a `z`
      # method (a Geom::Vector3d or a stub), and it is expected to be a unit vector.
      # Rules, in order: a perspective camera is 'other'; a downward view (z <= -0.99) is 'plan',
      # even with a section plane; an orthographic view that is horizontal (|z| <= 0.01) with no
      # section plane is 'elevation'; any other orthographic view with a section plane is
      # 'section'; everything else is 'other'.
      def self.classify(perspective:, direction:, section:)
        return 'other' if perspective

        z = direction.z.to_f
        return 'plan' if z <= PLAN_MAX_Z
        return 'elevation' if z.abs <= ELEVATION_MAX_ABS_Z && !section
        return 'section' if section

        'other'
      end

      def self.scene(page, index)
        camera = page.camera
        unit = camera.direction.normalize
        section = section_fields(page)

        {
          **page_fields(page, index, camera),
          'camera' => camera_fields(camera, unit),
          **section,
          'hidden_tags' => hidden_tags(page),
          'kind' => kind_for(camera, unit, section)
        }
      end

      def self.page_fields(page, index, camera)
        { 'index' => index, 'name' => page.name, 'description' => page.description,
          'stores_camera' => page.use_camera?, 'perspective' => camera.perspective? }
      end

      def self.section_fields(page)
        { 'section_planes_saved' => page.use_section_planes?,
          'section_active' => !Array(page.active_section_planes).empty? }
      end

      def self.kind_for(camera, unit, section)
        classify(perspective: camera.perspective?, direction: unit,
                 section: section['section_planes_saved'] || section['section_active'])
      end

      def self.camera_fields(camera, unit)
        { 'eye' => point_m(camera.eye), 'target' => point_m(camera.target),
          'direction' => direction_unit(unit) }
      end

      def self.selected_index(page_list, selected)
        return nil if selected.nil?

        position = page_list.index { |page| page == selected }
        return nil if position.nil?

        position + 1
      end

      # Page#layers returns nil when use_hidden_layers? is false, which means no tags to report.
      def self.hidden_tags(page)
        Array(page.layers).map(&:name)
      end

      def self.point_m(point)
        { 'x' => to_m(point.x), 'y' => to_m(point.y), 'z' => to_m(point.z) }
      end

      def self.direction_unit(vector)
        {
          'x' => vector.x.to_f.round(DIRECTION_DECIMALS),
          'y' => vector.y.to_f.round(DIRECTION_DECIMALS),
          'z' => vector.z.to_f.round(DIRECTION_DECIMALS)
        }
      end

      def self.to_m(length)
        (length.to_f * INCH_TO_METER).round(METER_DECIMALS)
      end

      private_class_method :scene, :page_fields, :section_fields, :kind_for, :camera_fields,
                           :selected_index, :hidden_tags, :point_m, :direction_unit, :to_m
    end
  end
end
