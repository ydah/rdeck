# frozen_string_literal: true

require "tempfile"

module Limner
  # ImageUploader handles uploading images to Google Drive
  class ImageUploader
    def initialize(drive_service, folder_id: nil)
      @drive_service = drive_service
      @folder_id = folder_id
      @uploaded_files = []
    end

    def upload(image)
      # Create a temporary file
      temp_file = create_temp_file(image)

      begin
        # Upload to Drive
        file_metadata = Google::Apis::DriveV3::File.new(
          name: "limner_temp_#{Time.now.to_i}_#{rand(10000)}#{image.mime_type_to_ext}",
          parents: @folder_id ? [@folder_id] : nil
        )

        file = @drive_service.create_file(
          file_metadata,
          fields: "id,webContentLink,webViewLink",
          upload_source: temp_file.path,
          content_type: image.mime_type,
          supports_all_drives: true
        )

        # Make file publicly readable
        permission = Google::Apis::DriveV3::Permission.new(
          type: "anyone",
          role: "reader"
        )

        @drive_service.create_permission(
          file.id,
          permission,
          supports_all_drives: true
        )

        # Track uploaded file for cleanup
        @uploaded_files << file.id

        # Return web content link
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
        begin
          @drive_service.delete_file(file_id, supports_all_drives: true)
        rescue Google::Apis::Error => e
          warn "Failed to delete temporary file #{file_id}: #{e.message}"
        end
      end
      @uploaded_files.clear
    end

    private

    def create_temp_file(image)
      ext = image.mime_type_to_ext
      temp_file = Tempfile.new(["limner_image", ext])
      temp_file.binmode
      temp_file.write(image.data)
      temp_file.flush
      temp_file.rewind
      temp_file
    end
  end
end
