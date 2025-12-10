# frozen_string_literal: true

require "net/http"
require "uri"
require "zlib"

module Limner
  # Image represents an image with metadata and comparison capabilities
  class Image
    MIME_PNG = "image/png"
    MIME_JPEG = "image/jpeg"
    MIME_GIF = "image/gif"

    attr_accessor :data, :mime_type, :url, :from_markdown
    attr_accessor :checksum, :phash, :mod_time, :link

    def initialize(path_or_url, from_markdown: false, link: "")
      @from_markdown = from_markdown
      @link = link
      load_from(path_or_url)
    end

    def equivalent?(other)
      return false unless other.is_a?(Image)
      return false if mime_type != other.mime_type
      return false if link != other.link
      return true if checksum == other.checksum

      # Simplified hash comparison
      # In a full implementation, this would use proper perceptual hashing
      false
    end

    def checksum
      @checksum ||= Zlib.crc32(data)
    end

    def phash
      @phash ||= calculate_phash
    end

    def mime_type_to_ext
      case mime_type
      when MIME_PNG then ".png"
      when MIME_JPEG then ".jpg"
      when MIME_GIF then ".gif"
      else ".png"
      end
    end

    private

    def load_from(path_or_url)
      if path_or_url.start_with?("http://", "https://")
        load_from_url(path_or_url)
      else
        load_from_file(path_or_url)
      end
    end

    def load_from_url(url_str)
      @url = url_str
      uri = URI.parse(url_str)
      response = Net::HTTP.get_response(uri)
      raise Error, "Failed to fetch image from #{url_str}: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      @data = response.body
      @mime_type = detect_mime_type(response["content-type"])
      @mod_time = Time.now
    end

    def load_from_file(path)
      raise Error, "Image file not found: #{path}" unless File.exist?(path)

      @data = File.binread(path)
      @mime_type = detect_mime_type_from_data(@data)
      @mod_time = File.mtime(path)
      @url = "file://#{File.expand_path(path)}"
    end

    def detect_mime_type(content_type)
      return MIME_PNG if content_type&.include?("png")
      return MIME_JPEG if content_type&.include?("jpeg") || content_type&.include?("jpg")
      return MIME_GIF if content_type&.include?("gif")

      detect_mime_type_from_data(@data)
    end

    def detect_mime_type_from_data(data)
      # PNG signature
      return MIME_PNG if data[0, 8] == "\x89PNG\r\n\x1A\n".b
      # JPEG signature
      return MIME_JPEG if data[0, 2] == "\xFF\xD8".b
      # GIF signature
      return MIME_GIF if data[0, 6] == "GIF87a" || data[0, 6] == "GIF89a"

      MIME_PNG # default
    end

    def calculate_phash
      # Simplified perceptual hash calculation
      # In a full implementation, this would use proper image hashing
      # For now, we'll use a simple checksum-based approach
      checksum
    rescue StandardError => e
      warn "Failed to calculate pHash: #{e.message}"
      nil
    end
  end
end
