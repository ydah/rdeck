# frozen_string_literal: true

require "yaml"

module Limner
  module Markdown
    # Frontmatter represents YAML frontmatter from a Markdown document
    class Frontmatter
      attr_accessor :presentation_id, :title, :breaks, :defaults, :code_block_to_image_command

      def initialize(attrs = {})
        @presentation_id = attrs[:presentationID] || attrs["presentationID"]
        @title = attrs[:title] || attrs["title"]
        @breaks = attrs[:breaks] || attrs["breaks"]
        @defaults = parse_defaults(attrs[:defaults] || attrs["defaults"])
        @code_block_to_image_command = attrs[:codeBlockToImageCommand] || attrs["codeBlockToImageCommand"]
      end

      def self.extract(content)
        return [nil, content] unless content.start_with?("---\n")

        # Find the closing ---
        lines = content.lines
        return [nil, content] unless lines.first == "---\n"

        closing_index = lines[1..].index { |line| line.strip == "---" }
        return [nil, content] unless closing_index

        yaml_content = lines[1..closing_index].join
        body_content = lines[(closing_index + 2)..].join

        begin
          yaml = YAML.safe_load(yaml_content, permitted_classes: [Symbol], symbolize_names: true)
          frontmatter = new(yaml || {})
          [frontmatter, body_content]
        rescue Psych::SyntaxError => e
          warn "Failed to parse frontmatter: #{e.message}"
          [nil, content]
        end
      end

      def self.apply_to_file(file_path, title, presentation_id)
        content = File.exist?(file_path) ? File.read(file_path) : ""
        frontmatter, body = extract(content)

        frontmatter ||= new
        frontmatter.title = title if title
        frontmatter.presentation_id = presentation_id if presentation_id

        new_content = to_yaml_frontmatter(frontmatter) + "\n" + body
        File.write(file_path, new_content)
      end

      def self.to_yaml_frontmatter(frontmatter)
        hash = {}
        hash["presentationID"] = frontmatter.presentation_id if frontmatter.presentation_id
        hash["title"] = frontmatter.title if frontmatter.title
        hash["breaks"] = frontmatter.breaks unless frontmatter.breaks.nil?
        hash["defaults"] = frontmatter.defaults if frontmatter.defaults && !frontmatter.defaults.empty?
        hash["codeBlockToImageCommand"] = frontmatter.code_block_to_image_command if frontmatter.code_block_to_image_command

        "---\n#{hash.to_yaml.sub(/^---\n/, "")}---"
      end

      private

      def parse_defaults(defaults_array)
        return [] unless defaults_array.is_a?(Array)

        defaults_array.map { |default| DefaultCondition.new(default) }
      end
    end
  end
end
