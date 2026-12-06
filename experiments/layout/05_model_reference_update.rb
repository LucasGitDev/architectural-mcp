# frozen_string_literal: true

# Experiment 5: how Layout::SketchUpModel references react to a changed .skp.
#
# Purpose:
#   5a. Reopen the .layout from experiment 4 and record render_needed? for each
#       SketchUp viewport, then call render and record the result.
#   5b. Copy the fixture to a base file, open the copy in SketchUp, change it in one
#       operation, and save it under a NEW changed-copy path. The original fixture
#       is not modified.
#   5c. Layout references cannot be re-pointed in the API, so create a NEW layout
#       from the experiment 4 layout with one extra viewport of the changed copy.
#   5d. Reopen that layout, record render_needed? for each viewport, call render,
#       and record the result.
#
# Preconditions:
#   - SketchUp 2025 and LayOut 2025 on Windows 11. LayOut must be CLOSED for this run.
#   - Experiment 0 fixture and experiment 4 layout exist in the output directory.
#   - None of the archmcp_exp_05_* output names exist yet.
#   - Save or close any work first. Step 5b calls Sketchup.open_file on the copy. On
#     Windows SketchUp shows one model per window process, so the copy REPLACES the
#     current model (SketchUp may ask to save the current one: answer No or Cancel as
#     appropriate and record what happened).
#
# Console call (Window > Ruby Console):
#   load 'C:/archmcp-exp/repo/experiments/layout/05_model_reference_update.rb'
#   ArchMcpExperiments::ModelReferenceUpdate.run(
#     'C:/archmcp-exp/out',
#     'C:/archmcp-exp/out/archmcp_exp_04_mvp.layout',
#     'C:/archmcp-exp/out/archmcp_exp_fixture.skp'
#   )
#
# Observe:
#   - RESULT render_needed lines before and after the change, and the render results.
#   - The viewport of the changed copy shows the added CHANGED box after render.
#   - Record every ERROR line verbatim.
#   - Afterwards, reopen the model you need before other experiments.

module ArchMcpExperiments
  # Checks render_needed? and render for SketchUp viewports before and after a source change.
  module ModelReferenceUpdate
    FILE_BASE = 'archmcp_exp_05_fixture_base.skp'
    FILE_CHANGED = 'archmcp_exp_05_fixture_changed.skp'
    FILE_REF_CHANGED = 'archmcp_exp_05_ref_changed.layout'
    OPERATION_NAME = 'ArchMCP Exp 05 Change Copy'

    def self.run(output_dir, layout_path, fixture_path)
      raise "layout not found: #{layout_path}" unless File.exist?(layout_path)
      raise "fixture not found: #{fixture_path}" unless File.exist?(fixture_path)

      check_outputs!(output_dir)
      check_viewports(layout_path, 'before_change')
      changed = step('05b_make_changed_copy') { make_changed_copy(output_dir, fixture_path) }
      return unless changed

      ref = step('05c_new_layout_with_changed_ref') do
        add_changed_reference(layout_path, changed, File.join(output_dir, FILE_REF_CHANGED))
      end
      check_viewports(ref, 'after_change') if ref
    end

    def self.check_outputs!(output_dir)
      [FILE_BASE, FILE_CHANGED, FILE_REF_CHANGED].each do |name|
        path = File.join(output_dir, name)
        raise "output already exists, refusing to overwrite: #{path}" if File.exist?(path)
      end
    end

    # Opens a layout and, for each SketchUp viewport, records render_needed? and renders it.
    def self.check_viewports(layout_path, label)
      doc = step("05_open_#{label}") { Layout::Document.open(layout_path) }
      return unless doc

      viewports(doc).each_with_index do |viewport, index|
        needed = step("05_render_needed_#{label}_#{index}") { viewport.render_needed? }
        puts "RESULT #{label}_viewport=#{index} render_needed=#{needed}"
        step("05_render_#{label}_#{index}") { viewport.render }
      end
    end

    def self.viewports(doc)
      found = []
      doc.pages.each do |page|
        page.entities.each { |entity| found << entity if entity.is_a?(Layout::SketchUpModel) }
      end
      found
    end

    # Copies the fixture, opens the copy, changes it in one operation, and saves it
    # under a new path. The original fixture is never written.
    def self.make_changed_copy(output_dir, fixture_path)
      require 'fileutils'
      base = File.join(output_dir, FILE_BASE)
      changed = File.join(output_dir, FILE_CHANGED)
      FileUtils.cp(fixture_path, base)
      model = open_copy(base)
      add_change(model)
      model.save(changed)
      puts "RESULT changed_copy=#{changed}"
      changed
    end

    # Opens the copy (replacing the current model on Windows) and checks it is active.
    def self.open_copy(base)
      status = Sketchup.open_file(base, with_status: true)
      raise "Sketchup.open_file failed for #{base}" unless status

      model = Sketchup.active_model
      raise "active model is not the copy: #{model.path}" unless File.identical?(model.path, base)

      model
    end

    def self.add_change(model)
      model.start_operation(OPERATION_NAME, true)
      group = model.entities.add_group
      group.entities.add_face(change_corners.map { |c| Geom::Point3d.new(*c) }).pushpull(2.m)
      model.commit_operation
    rescue StandardError
      model.abort_operation
      raise
    end

    # A 2 m by 2 m square, 2 m west of the fixture origin.
    def self.change_corners
      [[-3.m, 0, 0], [-1.m, 0, 0], [-1.m, 2.m, 0], [-3.m, 2.m, 0]]
    end

    # Adds one viewport of the changed copy to the experiment 4 layout and saves it as a new file.
    def self.add_changed_reference(layout_path, changed, new_path)
      doc = Layout::Document.open(layout_path)
      page = doc.pages[0]
      viewport = Layout::SketchUpModel.new(changed, quarter_page_bounds(doc))
      doc.add_entity(viewport, doc.layers[0], page)
      doc.save(new_path)
      puts "RESULT ref_layout=#{new_path}"
      new_path
    end

    # Bottom-right quarter of the paper. PageInfo width/height are inches per the docs.
    def self.quarter_page_bounds(doc)
      w = doc.page_info.width.to_f
      h = doc.page_info.height.to_f
      Geom::Bounds2d.new(w / 2, h / 2, w / 2.5, h / 2.5)
    end

    # Runs one step. On failure prints an ERROR line and returns nil.
    def self.step(name)
      result = yield
      puts "RESULT step=#{name} status=ok"
      result
    rescue StandardError => e
      puts "ERROR step=#{name} class=#{e.class} message=#{e.message.tr("\n", ' ')}"
      nil
    end
  end
end
