# frozen_string_literal: true

module Limner
  # Slide represents a single slide in a presentation
  class Slide
    attr_accessor :layout, :freeze, :skip
    attr_accessor :titles, :title_bodies
    attr_accessor :subtitles, :subtitle_bodies
    attr_accessor :bodies, :images
    attr_accessor :block_quotes, :tables
    attr_accessor :speaker_note
    attr_accessor :new_slide, :delete_slide

    def initialize(attrs = {})
      @layout = attrs[:layout] || ""
      @freeze = attrs[:freeze] || false
      @skip = attrs[:skip] || false
      @titles = attrs[:titles] || []
      @title_bodies = attrs[:title_bodies] || []
      @subtitles = attrs[:subtitles] || []
      @subtitle_bodies = attrs[:subtitle_bodies] || []
      @bodies = attrs[:bodies] || []
      @images = attrs[:images] || []
      @block_quotes = attrs[:block_quotes] || []
      @tables = attrs[:tables] || []
      @speaker_note = attrs[:speaker_note] || ""
      @new_slide = false
      @delete_slide = false
    end

    def ==(other)
      return false unless other.is_a?(Slide)

      layout == other.layout &&
        titles == other.titles &&
        title_bodies == other.title_bodies &&
        subtitles == other.subtitles &&
        subtitle_bodies == other.subtitle_bodies &&
        bodies_equal?(bodies, other.bodies) &&
        images_equivalent?(images, other.images) &&
        block_quotes == other.block_quotes &&
        tables == other.tables &&
        speaker_note == other.speaker_note
    end

    def empty?
      titles.empty? &&
        subtitles.empty? &&
        bodies.empty? &&
        images.empty? &&
        block_quotes.empty? &&
        tables.empty?
    end

    private

    def bodies_equal?(a, b)
      return true if a == b
      return false if a.size != b.size

      a.zip(b).all? { |body_a, body_b| body_a == body_b }
    end

    def images_equivalent?(a, b)
      return true if a.size != b.size

      a.zip(b).all? { |img_a, img_b| img_a&.equivalent?(img_b) }
    end
  end
end
