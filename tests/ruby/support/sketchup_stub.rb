# frozen_string_literal: true

# Minimal stand-in for the SketchUp Ruby API, covering only what the pure-Ruby code uses.
# It is not a `_test.rb` file, so the Makefile glob does not load it as a test.
module Sketchup
  # Records the undo-step lifecycle so tests can assert on it.
  class FakeModel
    attr_reader :calls

    def initialize
      @calls = []
    end

    # The second argument is positional, as in the SketchUp API. Callers always pass it.
    def start_operation(name, disable_ui)
      @calls << [:start_operation, name, disable_ui]
    end

    def commit_operation
      @calls << [:commit_operation]
    end

    def abort_operation
      @calls << [:abort_operation]
    end
  end

  class << self
    attr_accessor :version

    def active_model
      @active_model ||= FakeModel.new
    end

    def reset!
      @version = '25.0.0'
      @active_model = nil
    end
  end

  reset!
end
