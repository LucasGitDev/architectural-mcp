# frozen_string_literal: true

module ArchitecturalMcp
  # Adapter from the BridgeServer timer interface to SketchUp's UI timers.
  # UNVERIFIED: repeating UI.start_timer behaviour inside SketchUp 2025 on Windows (validation
  # pack, TASK-8 experiment 2).
  class UiTimer
    def start(seconds, &)
      UI.start_timer(seconds, true, &)
    end

    def stop(id)
      UI.stop_timer(id)
    end
  end
end
