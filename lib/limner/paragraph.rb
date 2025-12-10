# frozen_string_literal: true

module Limner
  # Paragraph represents a single paragraph with bullet styling
  class Paragraph
    BULLET_NONE = ""
    BULLET_DASH = "-"
    BULLET_NUMBERED = "1"

    attr_accessor :fragments, :bullet, :nesting

    def initialize(fragments: [], bullet: BULLET_NONE, nesting: 0)
      @fragments = fragments
      @bullet = bullet
      @nesting = nesting
    end

    def ==(other)
      return false unless other.is_a?(Paragraph)

      bullet == other.bullet &&
        nesting == other.nesting &&
        fragments == other.fragments
    end

    def text
      fragments.map(&:value).join
    end

    def empty?
      fragments.empty? || fragments.all?(&:empty?)
    end
  end
end
