# frozen_string_literal: true

# Experiment 6: one named operation is one undo step.
#
# Purpose: check that an edit wrapped in start_operation / commit_operation is
# reverted by a single Ctrl+Z, and that the script itself does not save.
#
# Preconditions:
#   - SketchUp 2025 on Windows 11. Use a COPY of the fixture (for example
#     archmcp_exp_fixture.skp copied to the scratch folder and opened), not the
#     model you care about. The script edits the active model.
#   - Open the copy first, so the active model is the copy. Do not run this
#     against the model you care about.
#
# Console call (Window > Ruby Console):
#   load 'C:/archmcp-exp/repo/experiments/sketchup/06_undo_operation.rb'
#   ArchMcpExperiments::UndoOperation.run
#
# Observe (operator steps are in the runbook):
#   1. The script prints RESULT marker_added=true and the entity count before and after.
#   2. A 1 m cube group (the marker) appears at the model origin.
#   3. Check the Edit menu shows "Undo ArchMCP Exp Undo Probe".
#      Press Ctrl+Z ONCE. The marker must disappear, and nothing else should change.
#   4. Record: marker removed by one undo (yes/no); any other change (yes/no).
#   Do not save the model in this experiment.

module ArchMcpExperiments
  # Adds a marker group inside one operation and reports the entity counts.
  module UndoOperation
    OPERATION_NAME = 'ArchMCP Exp Undo Probe'

    def self.run
      model = Sketchup.active_model
      raise 'no active model' unless model

      before = model.entities.size
      add_marker(model)
      puts "RESULT entities_before=#{before}"
      puts "RESULT entities_after=#{model.entities.size}"
      puts "RESULT marker_added=#{model.entities.size == before + 1}"
      puts 'RESULT next_step=press Ctrl+Z once and check the marker disappears'
    end

    # Groups the marker in one named operation. Aborts on exception so no partial edit remains.
    def self.add_marker(model)
      model.start_operation(OPERATION_NAME, true)
      group = model.entities.add_group
      corners = [[0, 0, 0], [1.m, 0, 0], [1.m, 1.m, 0], [0, 1.m, 0]]
      face = group.entities.add_face(corners.map { |c| Geom::Point3d.new(*c) })
      face.pushpull(1.m)
      model.commit_operation
    rescue StandardError
      model.abort_operation
      raise
    end
  end
end
