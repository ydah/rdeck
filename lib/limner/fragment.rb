# frozen_string_literal: true

module Limner
  # Fragment represents a styled text fragment within a paragraph
  class Fragment
    attr_accessor :value, :bold, :italic, :link, :code, :style_name

    def initialize(value: "", bold: false, italic: false, link: "", code: false, style_name: "")
      @value = value
      @bold = bold
      @italic = italic
      @link = link
      @code = code
      @style_name = style_name
    end

    def ==(other)
      return false unless other.is_a?(Fragment)

      value == other.value && styles_equal?(other)
    end

    def styles_equal?(other)
      bold == other.bold &&
        italic == other.italic &&
        link == other.link &&
        code == other.code &&
        style_name == other.style_name
    end

    def empty?
      value.empty?
    end
  end
end
