# frozen_string_literal: true

module Limner
  # BlockQuote represents a quoted block of text
  class BlockQuote
    attr_accessor :paragraphs, :nesting

    def initialize(paragraphs: [], nesting: 0)
      @paragraphs = paragraphs
      @nesting = nesting
    end

    def ==(other)
      return false unless other.is_a?(BlockQuote)

      paragraphs == other.paragraphs &&
        nesting == other.nesting
    end

    def text
      paragraphs.map(&:text).join("\n")
    end

    def empty?
      paragraphs.empty? || paragraphs.all?(&:empty?)
    end
  end
end
