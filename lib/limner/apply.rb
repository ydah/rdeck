# frozen_string_literal: true

module Limner
  # Apply handles applying slides to a presentation
  class Apply
    attr_reader :presentation

    def initialize(presentation)
      @presentation = presentation
      @request_builder = nil
      @image_uploader = nil
    end

    def apply(slides, pages: nil, folder_id: nil)
      pages ||= (1..slides.size).to_a

      presentation.refresh

      # Initialize helpers
      require_relative "request_builder"
      require_relative "image_uploader"
      @request_builder = RequestBuilder.new(presentation)
      @image_uploader = ImageUploader.new(presentation.drive_service, folder_id: folder_id)

      begin
        # Get current slides
        before = presentation.current_slides
        after = build_after_slides(before, slides, pages)

        # Generate actions
        generator = ActionGenerator.new
        actions = generator.generate(before, after)

        # Preload and upload images
        preload_images(actions)

        # Execute actions
        execute_actions(actions)

        presentation.refresh
      ensure
        # Cleanup uploaded images
        @image_uploader&.cleanup
      end
    end

    private

    def build_after_slides(before, slides, pages)
      # Build the target slide set based on pages
      after = before.dup

      pages.each_with_index do |page, idx|
        slide = slides[page - 1]
        next unless slide

        if idx < after.size
          after[idx] = slide
        else
          after << slide
        end
      end

      after
    end

    def preload_images(actions)
      # Find all images that need to be uploaded
      images = []

      actions.each do |action|
        next unless [:append, :update].include?(action.type)
        next unless action.slide

        images += action.slide.images if action.slide.images
      end

      # Upload images in parallel
      images.each do |image|
        next unless image.from_markdown

        @image_uploader.upload(image)
      end
    end

    def execute_actions(actions)
      append_count = 0
      appending_requests = []
      update_requests = []
      delete_indices = []
      current_slide_count = presentation.current_slides.size

      actions.each do |action|
        case action.type
        when :append
          # Create new slide
          layout = action.slide.layout.empty? ? "BLANK" : action.slide.layout
          index = current_slide_count + append_count

          # Create slide
          presentation.create_slide(index, layout)

          # Build update requests for new slide
          presentation.refresh
          new_slide = presentation.instance_variable_get(:@presentation).slides[index]
          requests = @request_builder.build_slide_update_requests(index, action.slide, new_slide)
          appending_requests += requests.compact

          append_count += 1

        when :update
          # Build update requests
          presentation.refresh
          existing_slide = presentation.instance_variable_get(:@presentation).slides[action.index]
          requests = @request_builder.build_slide_update_requests(action.index, action.slide, existing_slide)
          update_requests += requests.compact

        when :delete
          delete_indices << action.index

        when :move
          # Execute pending requests first
          presentation.batch_update(appending_requests + update_requests)
          appending_requests = []
          update_requests = []

          presentation.move_slide(action.index, action.move_to_index)
        end
      end

      # Execute remaining batch updates
      presentation.batch_update(appending_requests + update_requests)

      # Delete slides (in reverse order)
      presentation.delete_slides(delete_indices.sort.reverse) unless delete_indices.empty?
    end
  end
end
