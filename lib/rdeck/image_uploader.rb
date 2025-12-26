# frozen_string_literal: true

require 'tempfile'

module Rdeck
  class ImageUploader
    def initialize(drive_service, folder_id: nil)
      @drive_service = drive_service
      @folder_id = folder_id
      @uploaded_files = []
    end

    def upload(image)
      temp_file = create_temp_file(image)

      begin
        file_metadata = Google::Apis::DriveV3::File.new(
          name: "rdeck_temp_#{Time.now.to_i}_#{rand(10_000)}#{image.mime_type_to_ext}",
          parents: @folder_id ? [@folder_id] : nil
        )

        file = @drive_service.create_file(
          file_metadata,
          fields: 'id,webContentLink,webViewLink',
          upload_source: temp_file.path,
          content_type: image.mime_type,
          supports_all_drives: true
        )

        permission = Google::Apis::DriveV3::Permission.new(
          type: 'anyone',
          role: 'reader'
        )

        @drive_service.create_permission(
          file.id,
          permission,
          supports_all_drives: true
        )

        @uploaded_files << file.id

        file.web_content_link || file.web_view_link
      ensure
        temp_file.close
        temp_file.unlink
      end
    end

    def upload_batch(images)
      images.map { |image| upload(image) }
    end

    def cleanup
      @uploaded_files.each do |file_id|
        @drive_service.delete_file(file_id, supports_all_drives: true)
      rescue Google::Apis::Error => e
        warn "Failed to delete temporary file #{file_id}: #{e.message}"
      end
      @uploaded_files.clear
    end

    private

    def create_temp_file(image)
      ext = image.mime_type_to_ext
      temp_file = Tempfile.new(['rdeck_image', ext])
      temp_file.binmode
      temp_file.write(image.data)
      temp_file.flush
      temp_file.rewind
      temp_file
    end
  end
end
