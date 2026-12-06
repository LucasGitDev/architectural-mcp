# frozen_string_literal: true

require_relative 'test_helper'
require 'socket'
require 'tmpdir'
require 'architectural_mcp/runtime_file'
require 'architectural_mcp/bridge_server'

# BridgeServer over real loopback sockets, driven tick by tick with a manual timer and clock.
class BridgeServerTest < Minitest::Test
  # Captures the tick block instead of scheduling it.
  class ManualTimer
    attr_reader :block, :stopped

    def start(_seconds, &block)
      @block = block
      :manual
    end

    def stop(_id)
      @stopped = true
    end
  end

  def setup
    @now = 100.0
    @timer = ManualTimer.new
    @dir = Dir.mktmpdir
    @runtime = ArchitecturalMcp::RuntimeFile.new(File.join(@dir, 'bridge.json'))
    @server = ArchitecturalMcp::BridgeServer.new(
      registry: registry, config: config_with, timer: @timer, runtime_file: @runtime,
      clock: -> { @now }
    )
    @server.start
    @sockets = []
  end

  def teardown
    @sockets.each { |socket| socket.close unless socket.closed? }
    @server.stop
    FileUtils.rm_rf(@dir)
  end

  def registry
    registry = ArchitecturalMcp::MethodRegistry.new
    registry.register('sketchup.test_echo', idempotent: true, modifies_model: false,
                                            writes_files: false, destructive: false) { |params, _| params }
    registry
  end

  def connect
    socket = TCPSocket.new('127.0.0.1', @server.port)
    @sockets << socket
    socket
  end

  def ticks(count = 3)
    count.times do
      @timer.block.call
      sleep 0.01
    end
  end

  def read_reply(socket)
    ticks
    ready = socket.wait_readable(2)
    refute_nil ready, 'no reply from the bridge'
    JSON.parse(socket.gets)
  end

  def hello(socket, token: @server.token)
    socket.write(line(hello_request(token: token)))
    read_reply(socket)
  end

  def test_start_publishes_runtime_file_and_stop_removes_it
    data = JSON.parse(File.read(@runtime.path))
    assert_equal @server.port, data['port']
    assert_equal 64, data['token'].size
    assert_equal Process.pid, data['pid']
    @server.stop
    refute File.exist?(@runtime.path)
    assert @timer.stopped
  end

  def test_listener_binds_loopback_only
    assert_equal '127.0.0.1', @server.instance_variable_get(:@listener).addr[3]
  end

  def test_persistent_connection_serves_several_requests
    socket = connect
    assert hello(socket).key?('result')
    socket.write(line({ 'id' => 1, 'method' => 'sketchup.test_echo', 'params' => { 'a' => 1 } }))
    assert_equal({ 'id' => 1, 'result' => { 'a' => 1 } }, read_reply(socket))
    socket.write(line({ 'id' => 'two', 'method' => 'bridge.ping', 'params' => {} }))
    assert_equal 'two', read_reply(socket)['id']
  end

  def test_one_request_per_tick
    socket = connect
    hello(socket)
    socket.write(line({ 'id' => 1, 'method' => 'bridge.ping' }) + line({ 'id' => 2, 'method' => 'bridge.ping' }))
    sleep 0.05
    @timer.block.call
    first = JSON.parse(socket.gets)
    assert_equal 1, first['id']
    refute socket.wait_readable(0.05), 'second request must wait for the next tick'
    @timer.block.call
    assert_equal 2, JSON.parse(socket.gets)['id']
  end

  def test_wrong_token_is_refused_and_closed
    socket = connect
    reply = hello(socket, token: 'f' * 64)
    assert_equal 'auth_failed', reply['error']['code']
    ticks
    assert_nil socket.gets, 'connection must be closed after auth_failed'
  end

  def test_second_client_gets_busy
    first = connect
    hello(first)
    second = connect
    reply = read_reply(second)
    assert_nil reply['id']
    assert_equal 'busy', reply['error']['code']
  end

  def test_idle_client_does_not_block_ticks
    connect
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    ticks(5)
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
    assert_operator elapsed, :<, 0.5
  end

  def test_partial_line_times_out
    socket = connect
    hello(socket)
    socket.write('{"id":1,')
    ticks
    @now += ArchitecturalMcp::ClientConnection::PARTIAL_LINE_TIMEOUT_S + 1
    ticks
    assert_nil socket.gets, 'connection must be closed after a stalled partial line'
  end

  def test_reconnect_after_close_is_not_busy
    first = connect
    hello(first)
    first.close
    second = connect
    assert hello(second).key?('result')
  end

  def test_reentrant_tick_is_skipped
    @server.instance_variable_set(:@busy, true)
    socket = connect
    socket.write(line(hello_request(token: @server.token)))
    @timer.block.call
    refute socket.wait_readable(0.05), 're-entrant tick must not handle requests'
    @server.instance_variable_set(:@busy, false)
    assert read_reply(socket).key?('result')
  end
end
