# frozen_string_literal: true

# Experiment 3: LayOut document lifecycle (create, open, save, open-while-open).
#
# Purpose:
#   3a. Create a document (from a template if given, otherwise empty), add a page,
#       save it to a NEW .layout file. LayOut must be CLOSED.
#   3b. Open that file with Layout::Document.open and save it to another NEW path.
#   3c. (run_while_open) With the 3a file OPEN in the LayOut application, try to
#       open it, save to the same path, and save to a new path. Record errors verbatim.
#
# Preconditions:
#   - SketchUp 2025 and LayOut 2025 on Windows 11.
#   - Output directory exists (for example C:/archmcp-exp/out).
#   - 3a and 3b: LayOut is closed.
#   - Template (optional): a .layout file path. Leave it out for an empty document.
#   - 3c: run 3a first, then open archmcp_exp_03a_new.layout in the LayOut app.
#     Keep it open. Then run run_while_open.
#
# Console calls (Window > Ruby Console):
#   load 'C:/archmcp-exp/repo/experiments/layout/03_document_lifecycle.rb'
#   ArchMcpExperiments::DocumentLifecycle.run('C:/archmcp-exp/out')
#   ArchMcpExperiments::DocumentLifecycle.run('C:/archmcp-exp/out', 'C:/archmcp-exp/template.layout')
#   # After opening archmcp_exp_03a_new.layout in LayOut (keep it open):
#   ArchMcpExperiments::DocumentLifecycle.run_while_open('C:/archmcp-exp/out')
#
# Observe:
#   - RESULT lines for pages count and saved paths.
#   - 3c: the RESULT or ERROR line for each step. Copy the ERROR text verbatim.
#     Note whether LayOut shows a file-in-use or a save-conflict dialog.
#   - Never overwrite a file that is not created by these runs.

module ArchMcpExperiments
  # LayOut document create, open, save and open-while-open checks.
  module DocumentLifecycle
    FILE_CREATED = 'archmcp_exp_03a_new.layout'
    FILE_RESAVED = 'archmcp_exp_03b_resaved.layout'
    FILE_WHILE_OPEN = 'archmcp_exp_03c_new_path.layout'

    # 3a and 3b. Entry method.
    def self.run(output_dir, template_path = nil)
      created = File.join(output_dir, FILE_CREATED)
      resaved = File.join(output_dir, FILE_RESAVED)
      step('3a_create_and_save') { create_and_save(template_path, created) }
      step('3b_open_and_resave') { open_and_resave(created, resaved) }
    end

    # 3c. Requires that 03a produced FILE_CREATED and that it is open in LayOut.
    def self.run_while_open(output_dir)
      source = File.join(output_dir, FILE_CREATED)
      new_path = File.join(output_dir, FILE_WHILE_OPEN)
      raise "3a file missing, run run(output_dir) first: #{source}" unless File.exist?(source)

      doc = step('3c_open_while_open') { Layout::Document.open(source) }
      step('3c_save_same_path') { doc.save(source) } if doc
      step('3c_save_new_path') { save_new(doc, new_path) } if doc
    end

    def self.create_and_save(template_path, path)
      doc = template_path ? Layout::Document.new(template_path) : Layout::Document.new
      doc.pages.add('ArchMCP Exp 03 page')
      puts "RESULT 3a_pages=#{doc.pages.length}"
      save_new(doc, path)
    end

    def self.open_and_resave(source, path)
      doc = Layout::Document.open(source)
      puts "RESULT 3b_opened_pages=#{doc.pages.length} opened_path=#{doc.path}"
      save_new(doc, path)
    end

    # Refuses to overwrite: the target must not exist.
    def self.save_new(doc, path)
      raise "target already exists, refusing to overwrite: #{path}" if File.exist?(path)

      doc.save(path)
      puts "RESULT saved_path=#{path}"
      path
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
