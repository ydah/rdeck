# frozen_string_literal: true

require_relative 'rdeck/version'
require_relative 'rdeck/config'
require_relative 'rdeck/slide'
require_relative 'rdeck/body'
require_relative 'rdeck/paragraph'
require_relative 'rdeck/fragment'
require_relative 'rdeck/image'
require_relative 'rdeck/table'
require_relative 'rdeck/block_quote'
require_relative 'rdeck/client'
require_relative 'rdeck/presentation'
require_relative 'rdeck/hungarian'
require_relative 'rdeck/action_generator'
require_relative 'rdeck/request_builder'
require_relative 'rdeck/image_uploader'
require_relative 'rdeck/slide_extractor'
require_relative 'rdeck/retry_handler'
require_relative 'rdeck/apply'
require_relative 'rdeck/markdown/parser'
require_relative 'rdeck/markdown/frontmatter'
require_relative 'rdeck/markdown/cel_evaluator'
require_relative 'rdeck/cli'

module Rdeck
  class Error < StandardError; end
end
