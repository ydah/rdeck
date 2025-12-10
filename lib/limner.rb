# frozen_string_literal: true

require_relative "limner/version"
require_relative "limner/config"
require_relative "limner/slide"
require_relative "limner/body"
require_relative "limner/paragraph"
require_relative "limner/fragment"
require_relative "limner/image"
require_relative "limner/table"
require_relative "limner/block_quote"
require_relative "limner/client"
require_relative "limner/presentation"
require_relative "limner/hungarian"
require_relative "limner/action_generator"
require_relative "limner/request_builder"
require_relative "limner/image_uploader"
require_relative "limner/slide_extractor"
require_relative "limner/retry_handler"
require_relative "limner/apply"
require_relative "limner/markdown/parser"
require_relative "limner/markdown/frontmatter"
require_relative "limner/markdown/cel_evaluator"
require_relative "limner/cli"

module Limner
  class Error < StandardError; end
end
