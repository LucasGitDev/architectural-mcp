.PHONY: test lint test-python test-ruby lint-python lint-ruby rbz

RUFF ?= uv run ruff

test: test-python test-ruby

rbz:
	rm -f build/architectural_mcp-*.rbz
	uv run python scripts/build_rbz.py

test-python:
	uv run pytest tests/python

test-ruby:
	ruby -e 'Dir.glob("tests/ruby/**/*_test.rb").sort.each { |f| require File.expand_path(f) }'

lint: lint-python lint-ruby

lint-python:
	$(RUFF) check .
	$(RUFF) format --check .

lint-ruby:
	rubocop
