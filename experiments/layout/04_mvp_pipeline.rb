# frozen_string_literal: true

# Experiment 4: MVP pipeline (SketchUp model -> new LayOut document -> PDF).
#
# Purpose: from the fixture .skp, create a NEW .layout with one SketchUpModel
# viewport per scene (current_scene, orthographic, scale), a FormattedText title,
# save it, and export a PDF with Layout::Document#export.
#
# Preconditions:
#   - SketchUp 2025 and LayOut 2025 on Windows 11. LayOut may stay closed.
#   - The fixture from experiment 0 exists (archmcp_exp_fixture.skp).
#   - Output directory exists. The .layout and .pdf names must not exist yet.
#   - Template (optional): a .layout path. Leave it out for an empty document.
#
# Console call (Window > Ruby Console):
#   load 'C:/archmcp-exp/repo/experiments/layout/04_mvp_pipeline.rb'
#   ArchMcpExperiments::MvpPipeline.run('C:/archmcp-exp/out', 'C:/archmcp-exp/out/archmcp_exp_fixture.skp')
#
# Observe:
#   - RESULT scene_count, one RESULT viewport line per scene, saved and pdf lines.
#   - Open the .pdf in a viewer: one page per scene, each with a viewport, plus the title.
#   - Check the viewport scale: the constants SCALE and the unit assumptions are
#     NOT VERIFIED. Record what the viewport shows and the real size on paper.
#   - Any ERROR line: copy it verbatim.

module ArchMcpExperiments
  # Builds the MVP layout from the fixture and exports it to PDF.
  module MvpPipeline
    FILE_LAYOUT = 'archmcp_exp_04_mvp.layout'
    FILE_PDF = 'archmcp_exp_04_mvp.pdf'
    # Bounds are computed from Layout::PageInfo#width/#height, which the docs state are
    # in inches. ASSUMPTION: Geom::Bounds2d on a page uses the same unit. The run prints
    # the paper size so this can be checked against the template's paper size.
    MARGIN_RATIO = 0.05
    TITLE_HEIGHT_RATIO = 0.08
    # ASSUMPTION, NOT VERIFIED: scale= is the paper-to-model ratio, so 0.01 is 1:100.
    SCALE = 0.01

    def self.run(output_dir, skp_path, template_path = nil)
      layout_path = File.join(output_dir, FILE_LAYOUT)
      pdf_path = File.join(output_dir, FILE_PDF)
      check_inputs!(skp_path, [layout_path, pdf_path])
      doc = step('04_create_document') { new_document(template_path) }
      return unless doc

      paper = paper_size(doc)
      build_pages(doc, skp_path, paper)
      step('04_save_layout') { doc.save(layout_path) }
      step('04_export_pdf') { doc.export(pdf_path) }
      puts "RESULT pdf_exists=#{File.exist?(pdf_path)}"
    end

    def self.check_inputs!(skp_path, outputs)
      raise "fixture .skp not found: #{skp_path}" unless File.exist?(skp_path)

      outputs.each do |path|
        raise "output already exists, refusing to overwrite: #{path}" if File.exist?(path)
      end
    end

    def self.new_document(template_path)
      template_path ? Layout::Document.new(template_path) : Layout::Document.new
    end

    # Returns [width, height] of the paper as reported by PageInfo (inches per docs).
    def self.paper_size(doc)
      info = doc.page_info
      size = [info.width.to_f, info.height.to_f]
      puts "RESULT paper_width=#{size[0]} paper_height=#{size[1]} units_per_docs=inches"
      size
    end

    def self.viewport_bounds(paper)
      w, h = paper
      m = [w, h].min * MARGIN_RATIO
      title_h = h * TITLE_HEIGHT_RATIO
      [m, m, w - (2 * m), h - (3 * m) - title_h]
    end

    def self.title_bounds(paper)
      w, h = paper
      m = [w, h].min * MARGIN_RATIO
      title_h = h * TITLE_HEIGHT_RATIO
      [m, h - m - title_h, w - (2 * m), title_h]
    end

    # Scene index 0 is LayOut's default "Last saved SketchUp View"; model scenes start
    # at index 1 (SketchUpModel#current_scene= docs). One page per model scene.
    def self.build_pages(doc, skp_path, paper)
      box = bounds(viewport_bounds(paper))
      scenes = step('04_read_scenes') { Layout::SketchUpModel.new(skp_path, box).scenes } || []
      puts "RESULT scene_count=#{scenes.length} scenes=#{scenes.join(' | ')}"
      scenes.each_with_index.drop(1).each { |name, index| add_scene_page(doc, skp_path, box, name, index) }
      step('04_title') { add_title(doc, page_for(doc, 0, nil), paper) }
    end

    def self.add_scene_page(doc, skp_path, box, name, index)
      page = page_for(doc, index - 1, name)
      step("04_viewport_#{name}") { add_viewport(doc, page, skp_path, box, index) }
    end

    def self.page_for(doc, index, name)
      return doc.pages[index] if index < doc.pages.length

      doc.pages.add(name || "Scene #{index + 1}")
    end

    # Keeps the scene's own camera (no view= override); only sets the scale, which
    # requires an orthographic view. The fixture scenes are orthographic.
    def self.add_viewport(doc, page, skp_path, box, index)
      viewport = Layout::SketchUpModel.new(skp_path, box)
      viewport.current_scene = index
      name = viewport.scenes[index]
      puts "RESULT viewport scene=#{name} perspective=#{viewport.perspective?}"
      viewport.scale = SCALE
      doc.add_entity(viewport, doc.layers[0], page)
      puts "RESULT viewport scene=#{name} index=#{index} scale=#{viewport.scale} " \
           "camera_modified=#{viewport.camera_modified?}"
    end

    def self.add_title(doc, page, paper)
      title = Layout::FormattedText.new('ArchMCP experiment 04: MVP pipeline', bounds(title_bounds(paper)))
      doc.add_entity(title, doc.layers[0], page)
      puts 'RESULT title=added'
    end

    def self.bounds(values)
      Geom::Bounds2d.new(*values)
    end

    # Runs one step. On failure prints an ERROR line and returns nil.
    def self.step(name)
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      result = yield
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
      puts "RESULT step=#{name} status=ok seconds=#{elapsed.round(2)}"
      result
    rescue StandardError => e
      puts "ERROR step=#{name} class=#{e.class} message=#{e.message.tr("\n", ' ')}"
      nil
    end
  end
end
