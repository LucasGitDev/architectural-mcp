# frozen_string_literal: true

require 'socket'
require 'json'

# Experiment 2: bridge viability (loopback TCP polled by a UI timer).
#
# Purpose: check the bridge design in docs/architecture/bridge-protocol.md inside
# SketchUp 2025 on Windows 11:
#   2a. A UI.start_timer callback (0.1 s, repeating) accepts one client with
#       accept_nonblock and reads with read_nonblock into a buffer. No call ever waits
#       on I/O, so the UI thread is never blocked.
#   2b. The connection is persistent: several JSON lines on one connection, each
#       answered with one JSON line (at most one request handled per tick).
#   2c. An idle connected client (sends nothing) must not freeze SketchUp.
#   2d. A modal UI.messagebox opened from inside the timer callback (needed for the
#       eval_ruby confirmation, ADR 0002) shows and returns the answer.
#   2e. Whether Windows Defender Firewall prompts for the loopback listener.
#
# Preconditions:
#   - SketchUp 2025 on Windows 11. Any model may be open.
#   - TCP port 47831 on 127.0.0.1 is free.
#
# Console calls (Window > Ruby Console):
#   load 'C:/archmcp-exp/repo/experiments/sketchup/02_bridge_timer_tcp.rb'
#   ArchMcpExperiments::BridgeTimerTcp.start
#   (run the PowerShell client below in a SECOND window, see the runbook)
#   ArchMcpExperiments::BridgeTimerTcp.stop
#
# PowerShell client (2a, 2b, 2d): connect once, send three lines, read three replies.
#   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831)
#   $s = $c.GetStream(); $w = New-Object System.IO.StreamWriter($s); $w.AutoFlush = $true
#   $r = New-Object System.IO.StreamReader($s)
#   $w.WriteLine('{"id":1,"method":"echo","params":{"x":1}}'); $r.ReadLine()
#   $w.WriteLine('{"id":"two","method":"echo","params":{}}'); $r.ReadLine()
#   $w.WriteLine('{"id":3,"method":"modal","params":{}}'); $r.ReadLine()
#   $c.Close()
#
# PowerShell client (2c): connect and stay idle for 30 s.
#   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831); Start-Sleep 30; $c.Close()
#
# Observe:
#   - RESULT main_thread_in_timer=true or false.
#   - Each PowerShell ReadLine prints a JSON reply with the same id.
#   - The "modal" request shows ONE Yes/No dialog in SketchUp; the reply carries the answer.
#     Record whether RESULT reentrant_tick=true lines appear while the dialog is open.
#   - During 2c, SketchUp stays responsive (orbit, menus) for the whole 30 s.
#   - Whether a firewall prompt appears, and which answer was given.
#   - After stop: RESULT bridge_stopped=true; a new PowerShell connect must fail.

module ArchMcpExperiments
  # Loopback TCP bridge polled by UI.start_timer, fully non-blocking. Stop it with stop.
  module BridgeTimerTcp
    HOST = '127.0.0.1'
    DEFAULT_PORT = 47_831
    POLL_SECONDS = 0.1
    MAX_LINE_BYTES = 65_536

    @server = nil
    @client = nil
    @buffer = +''
    @timer_id = nil
    @logged_thread = false
    @busy = false

    def self.start(port = DEFAULT_PORT)
      raise 'bridge already running: call stop first' if @server

      @server = TCPServer.new(HOST, port)
      @timer_id = UI.start_timer(POLL_SECONDS, true) { tick }
      puts "RESULT bridge_port=#{port} bridge_started=true"
      port
    rescue StandardError => e
      report_error('bridge_start', e)
      stop
      nil
    end

    def self.stop
      UI.stop_timer(@timer_id) if @timer_id
      drop_client
      @server&.close
      @timer_id = nil
      @server = nil
      @logged_thread = false
      puts 'RESULT bridge_stopped=true'
      nil
    end

    # One timer tick: accept if no client, read what is available, handle at most one line.
    # Re-entrancy guard: a repeating timer can fire again while a modal dialog opened by a
    # previous tick is still open. Record whether that happens (RESULT reentrant_tick).
    def self.tick
      return puts('RESULT reentrant_tick=true') if @busy

      @busy = true
      process_tick
    ensure
      @busy = false
    end

    def self.process_tick
      log_thread_once
      @client ? read_available : accept_client
      handle_one_line
    rescue StandardError => e
      report_error('bridge_tick', e)
      drop_client
    end

    def self.accept_client
      client = @server.accept_nonblock(exception: false)
      return if client == :wait_readable

      @client = client
      @buffer = +''
      puts 'RESULT client_connected=true'
    end

    def self.read_available
      data = @client.read_nonblock(4096, exception: false)
      return if data == :wait_readable

      return drop_client('eof') if data.nil?

      @buffer << data
      drop_client('line_too_long') if @buffer.bytesize > MAX_LINE_BYTES && !@buffer.include?("\n")
    end

    def self.handle_one_line
      return unless @client && @buffer.include?("\n")

      line, @buffer = @buffer.split("\n", 2)
      @buffer ||= +''
      @client.write("#{JSON.generate(reply_for(line.chomp("\r")))}\n")
    end

    def self.reply_for(line)
      request = JSON.parse(line)
      { id: request['id'], result: dispatch(request), main_thread: Thread.current == Thread.main }
    rescue JSON::ParserError => e
      { id: nil, error: { code: 'parse_error', message: e.message } }
    end

    def self.dispatch(request)
      case request['method']
      when 'modal'
        answer = UI.messagebox('ArchMCP experiment 2d: allow this test call?', MB_YESNO)
        { modal_answer: answer == IDYES ? 'yes' : 'no' }
      else
        { echo: request['params'] }
      end
    end

    def self.drop_client(reason = nil)
      puts "RESULT client_disconnected reason=#{reason}" if reason && @client
      @client&.close
      @client = nil
      @buffer = +''
      nil
    end

    def self.log_thread_once
      return if @logged_thread

      @logged_thread = true
      puts "RESULT main_thread_in_timer=#{Thread.current == Thread.main}"
    end

    def self.report_error(step, error)
      puts "ERROR step=#{step} class=#{error.class} message=#{error.message.tr("\n", ' ')}"
    end

    private_class_method :tick, :process_tick, :accept_client, :read_available, :handle_one_line, :reply_for,
                         :dispatch, :drop_client, :log_thread_once, :report_error
  end
end
