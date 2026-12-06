# frozen_string_literal: true

# Experiment 0: reproducible fixture model.
#
# Purpose: build a simple model (four walls, a door, a window) with three scenes
# (Plan, Elevation, Section) and save it as a NEW .skp file. The fixture is the
# input for experiments 4 (MVP pipeline) and 5 (model reference update).
# The geometry is simple massing, not cut openings.
#
# Preconditions:
#   - SketchUp 2025 is open with an EMPTY and UNSAVED model: File > New, then delete
#     the template's scale figure (Edit > Select All, Delete). Default templates
#     contain a person figure, so a new model is not empty until it is removed.
#   - The output directory exists and does not yet contain archmcp_exp_fixture.skp.
#
# Console call (Window > Ruby Console):
#   load 'C:/archmcp-exp/repo/experiments/fixture/generate_fixture.rb'
#   ArchMcpExperiments::Fixture.run('C:/archmcp-exp/out')
#
# Observe:
#   - RESULT lines for the geometry, each scene, and the saved path.
#   - Four walls, a door and a window are visible; the Scenes tab lists Plan,
#     Elevation and Section.
#   - No ERROR lines. The model is now saved as the fixture file.
#   - Fixture model: undo is one operation per build phase (geometry, scenes).

module ArchMcpExperiments
  # Builds the fixture model and saves it as a new file.
  module Fixture
    FILE_NAME = 'archmcp_exp_fixture.skp'

    # Boxes in metres: [[min_x, min_y, min_z], [size_x, size_y, size_z]].
    BOXES = {
      'wall_south' => [[0, 0, 0], [8, 0.2, 3]],
      'wall_north' => [[0, 5.8, 0], [8, 0.2, 3]],
      'wall_west' => [[0, 0, 0], [0.2, 6, 3]],
      'wall_east' => [[7.8, 0, 0], [0.2, 6, 3]],
      'door' => [[3, 0, 0], [1, 0.25, 2.1]],
      'window' => [[2, 5.8, 0.9], [2, 0.25, 1.2]]
    }.freeze

    def self.run(output_dir)
      path = File.join(output_dir, FILE_NAME)
      raise "output file already exists, choose another directory: #{path}" if File.exist?(path)

      model = Sketchup.active_model
      check_empty_model!(model)
      build_geometry(model)
      build_scenes(model)
      saved = model.save(path)
      puts "RESULT fixture_path=#{path}"
      puts "RESULT fixture_saved=#{saved}"
      path
    end

    def self.check_empty_model!(model)
      return if model.path.empty? && !model.entities.size.positive?

      raise "model is not empty (#{model.entities.size} entities) or already saved: " \
            'use File > New, delete the template figure (Edit > Select All, Delete), run again'
    end

    def self.build_geometry(model)
      model.start_operation('ArchMCP Exp Fixture Geometry', true)
      BOXES.each_value { |origin, size| add_box(model.entities, origin, size) }
      model.commit_operation
      puts "RESULT geometry_groups=#{BOXES.size}"
    rescue StandardError
      model.abort_operation
      raise
    end

    def self.add_box(entities, origin, size)
      group = entities.add_group
      face = group.entities.add_face(base_corners(origin, size))
      face.reverse! if face.normal.z.negative?
      face.pushpull(size[2].m)
    end

    # Bottom rectangle of a box, counter-clockwise seen from above. Input in metres.
    def self.base_corners(origin, size)
      x, y, z = origin.map(&:m)
      dx = size[0].m
      dy = size[1].m
      [[x, y, z], [x + dx, y, z], [x + dx, y + dy, z], [x, y + dy, z]].map do |c|
        Geom::Point3d.new(*c)
      end
    end

    def self.build_scenes(model)
      model.start_operation('ArchMCP Exp Fixture Scenes', true)
      add_plan_scene(model)
      add_elevation_scene(model)
      add_section_scene(model)
      model.commit_operation
    rescue StandardError
      model.abort_operation
      raise
    end

    # Plan: orthographic top view. Added before any section plane exists.
    def self.add_plan_scene(model)
      set_camera(model, [4.m, 3.m, 20.m], [4.m, 3.m, 0], [0, 1, 0], perspective: false)
      model.pages.add('Plan')
      puts 'RESULT scene=Plan perspective=false'
    end

    # Elevation: orthographic front view from the south side.
    def self.add_elevation_scene(model)
      set_camera(model, [4.m, -15.m, 1.5.m], [4.m, 3.m, 1.5.m], [0, 0, 1], perspective: false)
      model.pages.add('Elevation')
      puts 'RESULT scene=Elevation perspective=false'
    end

    # Section: section plane at x = 3.5 m, orthographic view along -X.
    def self.add_section_scene(model)
      activate_section_plane(model)
      set_camera(model, [20.m, 3.m, 1.5.m], [3.5.m, 3.m, 1.5.m], [0, 0, 1], perspective: false)
      model.pages.add('Section')
      puts 'RESULT scene=Section perspective=false section_plane=x_3.5m'
    end

    def self.activate_section_plane(model)
      plane = model.entities.add_section_plane(
        Geom::Point3d.new(3.5.m, 3.m, 0), Geom::Vector3d.new(1, 0, 0)
      )
      plane.activate
    end

    def self.set_camera(model, eye, target, vertical, perspective:)
      camera = Sketchup::Camera.new(
        Geom::Point3d.new(*eye), Geom::Point3d.new(*target), Geom::Vector3d.new(*vertical), perspective
      )
      view = model.active_view
      view.camera = camera
      view.zoom_extents
    end
  end
end
