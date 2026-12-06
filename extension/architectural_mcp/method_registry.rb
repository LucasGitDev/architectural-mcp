# frozen_string_literal: true

module ArchitecturalMcp
  # Methods served by the extension, keyed by namespaced name (bridge-protocol.md, sections 5 and 7).
  #
  # Flags mirror the ADR 0002 safety rules:
  # - idempotent: the client may re-send the request after a lost response.
  # - modifies_model: the dispatcher runs the handler inside one named operation (undo step).
  # - writes_files: the dispatcher requires `overwrite: true` when `path` exists.
  # - destructive: the dispatcher requires `confirm: true`.
  #
  # Handlers are called as `handler.call(params, model)`. `model` is the SketchUp model for
  # modifies_model methods and nil otherwise.
  class MethodRegistry
    NAME_FORMAT = /\A(bridge|sketchup|layout|eval)\.[a-z][a-z0-9_]*\z/
    # Built into the dispatcher, so they cannot be registered.
    RESERVED = %w[bridge.hello bridge.ping].freeze

    Entry = Data.define(:name, :idempotent, :modifies_model, :writes_files, :destructive, :handler)

    def initialize
      @entries = {}
    end

    def register(name, idempotent:, modifies_model:, writes_files:, destructive:, &handler)
      validate_name!(name)
      raise ArgumentError, "#{name}: a handler block is required" if handler.nil?
      raise ArgumentError, "#{name}: already registered" if @entries.key?(name)

      flags = { idempotent: idempotent, modifies_model: modifies_model,
                writes_files: writes_files, destructive: destructive }
      flags.each { |flag, value| validate_flag!(name, flag, value) }

      @entries[name] = Entry.new(name: name, handler: handler, **flags)
    end

    def names
      @entries.keys
    end

    # Returns the Entry for `name`, or nil when no such method is registered.
    def fetch(name)
      @entries[name]
    end

    private

    def validate_name!(name)
      unless name.is_a?(String) && NAME_FORMAT.match?(name)
        raise ArgumentError,
              "method name must match #{NAME_FORMAT.source}: #{name.inspect}"
      end
      raise ArgumentError, "#{name} is reserved for the dispatcher" if RESERVED.include?(name)
    end

    def validate_flag!(name, flag, value)
      return if [true, false].include?(value)

      raise ArgumentError, "#{name}: #{flag} must be true or false"
    end
  end
end
