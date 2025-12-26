# frozen_string_literal: true

module Rdeck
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
      initialize_helpers(folder_id)

      before = presentation.current_slides
      after = build_after_slides(before, slides, pages)

      generator = ActionGenerator.new
      actions = generator.generate(before, after)

      preload_images(actions)

      execute_actions(actions)

      presentation.refresh
    ensure
      @image_uploader&.cleanup
    end

    private

    def initialize_helpers(folder_id)
      require_relative 'request_builder'
      require_relative 'image_uploader'
      @request_builder = RequestBuilder.new(presentation)
      @image_uploader = ImageUploader.new(presentation.drive_service, folder_id:)
    end

    def slide_layout_name(slide)
      slide&.slide_properties&.layout_object_id&.then do |layout_id|
        presentation_data = presentation.instance_variable_get(:@presentation)
        presentation_data&.layouts&.find { _1.object_id_prop == layout_id }&.layout_properties&.display_name
      end
    end

    def build_after_slides(before, slides, pages)
      before.dup.tap do |after|
        pages.each_with_index do |page, idx|
          slide = slides[page - 1]
          next unless slide

          idx < after.size ? after[idx] = slide : after << slide
        end
      end
    end

    def preload_images(actions)
      actions
        .filter { %i[append update].include?(_1.type) && _1.slide }
        .flat_map { _1.slide.images || [] }
        .filter(&:from_markdown)
        .each { @image_uploader.upload(_1) }
    end

    def execute_actions(actions)
      state = ExecutionState.new(presentation.current_slides.size)

      actions.each do |action|
        case action
        in { type: :append }
          handle_append(action, state)
        in { type: :update }
          handle_update(action, state)
        in { type: :delete }
          state.delete_indices << action.index
        in { type: :move }
          handle_move(action, state)
        end
      end

      presentation.batch_update(state.all_requests)

      presentation.delete_slides(state.delete_indices.sort.reverse) unless state.delete_indices.empty?
    end

    def handle_append(action, state)
      layout = action.slide.layout.empty? ? 'BLANK' : action.slide.layout
      index = state.current_slide_count + state.append_count

      presentation.create_slide(index, layout)

      presentation.refresh
      new_slide = current_slide_at(index)
      requests = @request_builder.build_slide_update_requests(index, action.slide, new_slide)
      state.appending_requests.concat(requests.compact)

      state.append_count += 1
    end

    def handle_update(action, state)
      presentation.refresh
      existing_slide = current_slide_at(action.index)

      current_layout = slide_layout_name(existing_slide)
      requested_layout = action.slide.layout

      if layout_change_needed?(current_layout, requested_layout)
        recreate_slide_with_new_layout(action, state, current_layout, requested_layout)
      else
        requests = @request_builder.build_slide_update_requests(action.index, action.slide, existing_slide)
        state.update_requests.concat(requests.compact)
      end
    end

    def handle_move(action, state)
      flush_pending_requests(state)
      presentation.move_slide(action.index, action.move_to_index)
    end

    def layout_change_needed?(current, requested)
      requested && !requested.empty? && current != requested
    end

    def recreate_slide_with_new_layout(action, state, current_layout, requested_layout)
      warn "Recreating slide #{action.index} to change layout from '#{current_layout}' to '#{requested_layout}'"

      flush_pending_requests(state)

      presentation.delete_slides([action.index])

      presentation.create_slide(action.index, requested_layout)

      presentation.refresh
      new_slide = current_slide_at(action.index)
      requests = @request_builder.build_slide_update_requests(action.index, action.slide, new_slide)

      presentation.batch_update(requests.compact)
    end

    def flush_pending_requests(state)
      presentation.batch_update(state.all_requests)
      state.clear_requests
    end

    def current_slide_at(index) = presentation.instance_variable_get(:@presentation).slides[index]

    class ExecutionState
      attr_accessor :append_count
      attr_reader :appending_requests, :update_requests, :delete_indices, :current_slide_count

      def initialize(current_slide_count)
        @current_slide_count = current_slide_count
        @append_count = 0
        @appending_requests = []
        @update_requests = []
        @delete_indices = []
      end

      def all_requests = appending_requests + update_requests

      def clear_requests
        @appending_requests = []
        @update_requests = []
      end
    end
  end
end
