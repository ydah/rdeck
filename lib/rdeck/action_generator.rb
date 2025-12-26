# frozen_string_literal: true

module Rdeck
  class ActionGenerator
    Action = Struct.new(:type, :index, :move_to_index, :slide, keyword_init: true)

    # Similarity scoring constants
    SCORE_EXACT_MATCH = 500
    SCORE_LAYOUT_MATCH = 50
    SCORE_TITLES_MATCH = 80
    SCORE_SUBTITLES_MATCH = 20
    SCORE_BODIES_MATCH = 160
    SCORE_IMAGES_MATCH = 40
    SCORE_BLOCK_QUOTES_MATCH = 30
    SCORE_TABLES_MATCH = 35
    SCORE_SAME_POSITION_WITH_LAYOUT = 8
    SCORE_EARLIER_POSITION_WITH_LAYOUT = 6
    SCORE_LATER_POSITION_WITH_LAYOUT = 4
    SCORE_FALLBACK_WITH_LAYOUT = 2
    SCORE_SAME_POSITION_WITHOUT_LAYOUT = 4
    SCORE_LATER_POSITION_WITHOUT_LAYOUT = 2

    def generate(before, after)
      before_copy = deep_copy(before)
      after_copy = deep_copy(after)

      adjusted_before, adjusted_after = adjust_slide_count(before_copy, after_copy)

      apply_freeze_marks(adjusted_before, adjusted_after)

      mapping = map_slides(adjusted_before, adjusted_after)

      apply_delete_marks(adjusted_before, adjusted_after, mapping)

      actions = []

      actions += generate_append_actions(adjusted_before)

      actions += generate_update_actions(adjusted_before, adjusted_after, mapping)

      actions += generate_delete_actions(adjusted_before, mapping)

      cleaned_after = remove_delete_marked(adjusted_after)
      actions += generate_move_actions(adjusted_before, cleaned_after, mapping)

      actions
    end

    private

    def deep_copy(slides)
      slides.map(&:dup)
    end

    def adjust_slide_count(before, after)
      size_diff = after.size - before.size

      if size_diff.positive?
        size_diff.times do
          slide = Slide.new
          slide.new_slide = true
          before << slide
        end
      elsif size_diff.negative?
        (-size_diff).times do
          after << Slide.new
        end
      end

      [before, after]
    end

    def apply_freeze_marks(before, after)
      before.each_with_index do |slide, i|
        after[i].freeze = true if slide.freeze
      end
    end

    def map_slides(before, after)
      n = before.size
      return {} if n.zero?

      similarity_matrix = Array.new(n) { Array.new(n, 0) }
      n.times do |i|
        n.times do |j|
          similarity_matrix[i][j] = calculate_similarity(before[i], after[j], i, j)
        end
      end

      require_relative 'hungarian'
      hungarian = Hungarian.new(similarity_matrix)
      hungarian.solve
    end

    def calculate_similarity(slide1, slide2, idx1, idx2)
      return SCORE_EXACT_MATCH if slide1 == slide2

      score = 0

      if slide1.layout == slide2.layout && !slide1.layout.empty?
        score += SCORE_LAYOUT_MATCH

        score += SCORE_TITLES_MATCH if slide1.titles == slide2.titles && !slide1.titles.empty?
        score += SCORE_SUBTITLES_MATCH if slide1.subtitles == slide2.subtitles && !slide1.subtitles.empty?
        score += SCORE_BODIES_MATCH if slide1.bodies == slide2.bodies
        score += SCORE_IMAGES_MATCH if images_equivalent?(slide1.images, slide2.images)
        score += SCORE_BLOCK_QUOTES_MATCH if slide1.block_quotes == slide2.block_quotes
        score += SCORE_TABLES_MATCH if slide1.tables == slide2.tables
      end

      if slide1.layout == slide2.layout && !slide1.layout.empty?
        score += if idx1 == idx2
                   SCORE_SAME_POSITION_WITH_LAYOUT
                 elsif idx2 < idx1
                   SCORE_EARLIER_POSITION_WITH_LAYOUT
                 elsif idx1 < idx2
                   SCORE_LATER_POSITION_WITH_LAYOUT
                 else
                   SCORE_FALLBACK_WITH_LAYOUT
                 end
      elsif idx1 == idx2
        score += SCORE_SAME_POSITION_WITHOUT_LAYOUT
      elsif idx1 < idx2
        score += SCORE_LATER_POSITION_WITHOUT_LAYOUT
      end

      score
    end

    def images_equivalent?(images1, images2)
      return true if images1.size != images2.size

      images1.zip(images2).all? { |img1, img2| img1&.equivalent?(img2) }
    end

    def apply_delete_marks(before, after, mapping)
      mapping.each do |before_idx, after_idx|
        before[before_idx].delete_slide = if after[after_idx].freeze
                                            false
                                          elsif before[before_idx].new_slide
                                            false
                                          else
                                            after[after_idx].empty?
                                          end
      end
    end

    def generate_append_actions(before)
      before.select { |s| s.new_slide && !s.delete_slide }
            .map { |s| Action.new(type: :append, slide: s) }
    end

    def generate_update_actions(before, after, mapping)
      actions = []

      mapping.each do |before_idx, after_idx|
        next if before[before_idx].delete_slide
        next if after[after_idx].freeze

        actions << Action.new(type: :update, index: before_idx, slide: after[after_idx])
      end

      actions
    end

    def generate_delete_actions(before, _mapping)
      before.each_with_index.select { |slide, _| slide.delete_slide }
            .map { |_, idx| Action.new(type: :delete, index: idx) }
    end

    def generate_move_actions(_before, _after, _mapping)
      []
    end

    def remove_delete_marked(slides)
      slides.reject(&:delete_slide)
    end
  end
end
