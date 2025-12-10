# frozen_string_literal: true

module Limner
  # Body represents a collection of paragraphs
  class Body
    attr_accessor :paragraphs

    def initialize(paragraphs: [])
      @paragraphs = paragraphs
    end

    def ==(other)
      return false unless other.is_a?(Body)

      paragraphs == other.paragraphs
    end

    def text
      paragraphs.map(&:text).join("\n")
    end

    def empty?
      paragraphs.empty? || paragraphs.all?(&:empty?)
    end
  end
end
