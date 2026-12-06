# frozen_string_literal: true

module ArchitecturalMcp
  # State of one connection. `close_requested?` tells the caller to close after writing the
  # response. It is set by every failed handshake and by any undecodable message received
  # before authentication.
  class Session
    def initialize
      @authenticated = false
      @close_requested = false
    end

    def authenticated?
      @authenticated
    end

    def authenticate!
      @authenticated = true
    end

    def close_requested?
      @close_requested
    end

    def request_close!
      @close_requested = true
    end
  end
end
