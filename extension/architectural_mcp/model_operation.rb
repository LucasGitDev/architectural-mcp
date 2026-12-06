# frozen_string_literal: true

require_relative 'errors'

module ArchitecturalMcp
  # Runs a block inside one named SketchUp operation, so that a single undo reverts it
  # (ADR 0002, section 4). A failure aborts the operation, which leaves the model unchanged.
  module ModelOperation
    def self.run(name, model, &)
      model.start_operation(name, true)
      result = attempt(name, model, &)
      model.commit_operation
      result
    end

    def self.attempt(name, model)
      yield
    rescue BridgeError
      model.abort_operation
      raise
    rescue StandardError => e
      model.abort_operation
      raise BridgeError.new(Errors::OPERATION_FAILED,
                            "#{name} raised; the model was not changed",
                            data: { 'exception' => e.class.name })
    end

    private_class_method :attempt
  end
end
