# frozen_string_literal: true

require 'minitest/autorun'

# Smoke test proving the Ruby test runner and toolchain work.
class SmokeTest < Minitest::Test
  def test_ruby_is_32_or_newer
    assert_operator Gem::Version.new(RUBY_VERSION), :>=, Gem::Version.new('3.2')
  end
end
