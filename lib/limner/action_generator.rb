# frozen_string_literal: true

module Limner
  # ActionGenerator generates actions needed to transform slides
  class ActionGenerator
    Action = Struct.new(:type, :index, :move_to_index, :slide, keyword_init: true)

    def generate(before, after)
      before_copy = deep_copy(before)
      after_copy = deep_copy(after)

      # Adjust slide count
      adjusted_before, adjusted_after = adjust_slide_count(before_copy, after_copy)

      # Apply freeze marks
      apply_freeze_marks(adjusted_before, adjusted_after)

      # Calculate mapping
      mapping = map_slides(adjusted_before, adjusted_after)

      # Apply delete marks
      apply_delete_marks(adjusted_before, adjusted_after, mapping)

      actions = []

      # Generate append actions
      actions += generate_append_actions(adjusted_before)

      # Generate update actions
      actions += generate_update_actions(adjusted_before, adjusted_after, mapping)

      # Generate delete actions
      actions += generate_delete_actions(adjusted_before, mapping)

      # Generate move actions
      cleaned_after = remove_delete_marked(adjusted_after)
      actions += generate_move_actions(adjusted_before, cleaned_after, mapping)

      actions
    end

    private

    def deep_copy(slides)
      slides.map { |slide| slide.dup }
    end

    def adjust_slide_count(before, after)
      size_diff = after.size - before.size

      if size_diff > 0
        # Add empty slides to before
        size_diff.times do
          slide = Slide.new
          slide.new_slide = true
          before << slide
        end
      elsif size_diff < 0
        # Add empty slides to after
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

      # Build similarity matrix
      similarity_matrix = Array.new(n) { Array.new(n, 0) }
      n.times do |i|
        n.times do |j|
          similarity_matrix[i][j] = calculate_similarity(before[i], after[j], i, j)
        end
      end

      # Use Hungarian algorithm for optimal matching
      require_relative "hungarian"
      hungarian = Hungarian.new(similarity_matrix)
      hungarian.solve
    end

    def calculate_similarity(slide1, slide2, idx1, idx2)
      return 500 if slide1 == slide2

      score = 0

      if slide1.layout == slide2.layout && !slide1.layout.empty?
        score += 50

        score += 80 if slide1.titles == slide2.titles && !slide1.titles.empty?
        score += 20 if slide1.subtitles == slide2.subtitles && !slide1.subtitles.empty?
        score += 160 if slide1.bodies == slide2.bodies
        score += 40 if images_equivalent?(slide1.images, slide2.images)
        score += 30 if slide1.block_quotes == slide2.block_quotes
        score += 35 if slide1.tables == slide2.tables
      end

      # Position bonus
      if slide1.layout == slide2.layout && !slide1.layout.empty?
        case
        when idx1 == idx2 then score += 8
        when idx2 < idx1 then score += 6
        when idx1 < idx2 then score += 4
        else score += 2
        end
      else
        case
        when idx1 == idx2 then score += 4
        when idx1 < idx2 then score += 2
        end
      end

      score
    end

    def images_equivalent?(images1, images2)
      return true if images1.size != images2.size

      images1.zip(images2).all? { |img1, img2| img1&.equivalent?(img2) }
    end

    def apply_delete_marks(before, after, mapping)
      mapping.each do |before_idx, after_idx|
        if after[after_idx].freeze
          before[before_idx].delete_slide = false
        elsif before[before_idx].new_slide
          before[before_idx].delete_slide = false
        else
          # Check if slide should be deleted
          before[before_idx].delete_slide = after[after_idx].empty?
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

    def generate_delete_actions(before, mapping)
      before.each_with_index.select { |slide, _| slide.delete_slide }
            .map { |_, idx| Action.new(type: :delete, index: idx) }
    end

    def generate_move_actions(before, after, mapping)
      actions = []

      # Simplified move logic
      # In a full implementation, this would calculate optimal moves

      actions
    end

    def remove_delete_marked(slides)
      slides.reject(&:delete_slide)
    end
  end
end

require "set"
