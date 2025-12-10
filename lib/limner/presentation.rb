# frozen_string_literal: true

module Limner
  # Presentation handles Google Slides presentation operations
  class Presentation
    LAYOUT_STYLE = "style"

    attr_reader :id, :client

    def initialize(id, client:)
      @id = id
      @client = client
      @presentation = nil
      @styles = {}
      @fresh = false
    end

    def refresh
      return if @fresh

      @presentation = client.slides_service.get_presentation(id)
      load_styles
      @fresh = true
    end

    def slides_service
      client.slides_service
    end

    def drive_service
      client.drive_service
    end

    def apply(slides, pages: nil)
      raise NotImplementedError, "Presentation#apply will be implemented in Apply class"
    end

    def list_layouts
      refresh
      @presentation.layouts.map { |l| l.layout_properties.display_name }
    end

    def create_slide(index, layout_name)
      refresh
      layout = find_layout(layout_name)
      raise Error, "Layout '#{layout_name}' not found" unless layout

      requests = [
        {
          create_slide: {
            object_id_prop: generate_object_id,
            insertion_index: index,
            slide_layout_reference: {
              layout_id: layout.object_id_prop
            }
          }
        }
      ]

      batch_update(requests)
      @fresh = false
    end

    def delete_slides(indices)
      return if indices.empty?

      refresh
      slide_ids = indices.map { |i| @presentation.slides[i].object_id_prop }

      requests = slide_ids.map do |slide_id|
        {
          delete_object: {
            object_id_prop: slide_id
          }
        }
      end

      batch_update(requests)
      @fresh = false
    end

    def move_slide(from_index, to_index)
      refresh
      slide_id = @presentation.slides[from_index].object_id_prop

      requests = [
        {
          update_slides_position: {
            slide_object_ids: [slide_id],
            insertion_index: to_index
          }
        }
      ]

      batch_update(requests)
      @fresh = false
    end

    def update_title(title)
      drive_service.update_file(
        id,
        Google::Apis::DriveV3::File.new(name: title),
        supports_all_drives: true
      )
    end

    def export_pdf
      drive_service.export_file(id, "application/pdf")
    end

    def self.create(client:, folder_id: nil)
      presentation = client.slides_service.create_presentation(
        Google::Apis::SlidesV1::Presentation.new(title: "Untitled Presentation")
      )

      if folder_id
        # Move to folder
        client.drive_service.update_file(
          presentation.presentation_id,
          Google::Apis::DriveV3::File.new,
          add_parents: folder_id,
          supports_all_drives: true
        )
      end

      new(presentation.presentation_id, client: client)
    end

    def self.create_from(base_id, client:, folder_id: nil)
      # Copy the base presentation
      copied = client.drive_service.copy_file(
        base_id,
        Google::Apis::DriveV3::File.new(name: "Copy of Presentation"),
        supports_all_drives: true
      )

      if folder_id
        client.drive_service.update_file(
          copied.id,
          Google::Apis::DriveV3::File.new,
          add_parents: folder_id,
          remove_parents: copied.parents&.join(","),
          supports_all_drives: true
        )
      end

      new(copied.id, client: client)
    end

    def self.list(client)
      query = "mimeType='application/vnd.google-apps.presentation'"
      result = client.drive_service.list_files(
        q: query,
        order_by: "modifiedTime desc",
        page_size: 100,
        supports_all_drives: true,
        include_items_from_all_drives: true
      )

      result.files.map do |file|
        OpenStruct.new(id: file.id, title: file.name)
      end
    end

    def current_slides
      refresh
      require_relative "slide_extractor"
      extractor = SlideExtractor.new(@presentation)
      extractor.extract_slides
    end

    def batch_update(requests)
      return if requests.empty?

      require_relative "retry_handler"

      # Split into batches of 1000 (API limit)
      requests.each_slice(1000) do |batch|
        RetryHandler.with_retry do
          req = Google::Apis::SlidesV1::BatchUpdatePresentationRequest.new(requests: batch)
          slides_service.batch_update_presentation(id, req)
        end
      end

      @fresh = false
    end

    private

    def load_styles
      @styles = {}
      return unless @presentation.layouts

      style_layout = @presentation.layouts.find do |layout|
        layout.layout_properties.display_name == LAYOUT_STYLE
      end

      return unless style_layout

      # Extract styles from style layout
      # This is a simplified version - full implementation would parse text boxes
      # and extract style information
    end

    def find_layout(name)
      return nil unless @presentation&.layouts

      @presentation.layouts.find do |layout|
        layout.layout_properties&.display_name == name
      end
    end

    def generate_object_id
      "obj_#{Time.now.to_i}_#{rand(100000)}"
    end
  end
end

require "ostruct"
