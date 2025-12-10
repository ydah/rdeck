# frozen_string_literal: true

require "yaml"

module Limner
  # Config manages application configuration
  class Config
    attr_accessor :breaks, :defaults, :code_block_to_image_command
    attr_accessor :folder_id, :base_presentation_id

    def initialize
      @breaks = false
      @defaults = []
      @code_block_to_image_command = nil
      @folder_id = nil
      @base_presentation_id = nil
    end

    def self.load(profile = nil)
      config = new
      config_path = find_config_path(profile)
      if config_path && File.exist?(config_path)
        yaml = YAML.safe_load(File.read(config_path), permitted_classes: [Symbol], symbolize_names: true)
        config.apply_yaml(yaml)
      end
      config
    end

    def self.find_config_path(profile = nil)
      base = xdg_config_home
      suffix = profile ? "-#{profile}" : ""

      [
        File.join(base, "limner", "config#{suffix}.yml"),
        File.join(base, "limner", "config#{suffix}.yaml")
      ].find { |path| File.exist?(path) }
    end

    def self.xdg_config_home
      ENV.fetch("XDG_CONFIG_HOME", File.expand_path("~/.config"))
    end

    def self.xdg_data_home
      ENV.fetch("XDG_DATA_HOME", File.expand_path("~/.local/share"))
    end

    def self.xdg_state_home
      ENV.fetch("XDG_STATE_HOME", File.expand_path("~/.local/state"))
    end

    def apply_yaml(yaml)
      @breaks = yaml[:breaks] if yaml.key?(:breaks)
      @defaults = parse_defaults(yaml[:defaults]) if yaml.key?(:defaults)
      @code_block_to_image_command = yaml[:codeBlockToImageCommand] if yaml.key?(:codeBlockToImageCommand)
      @folder_id = yaml[:folderID] if yaml.key?(:folderID)
      @base_presentation_id = yaml[:basePresentationID] if yaml.key?(:basePresentationID)
    end

    private

    def parse_defaults(defaults_array)
      return [] unless defaults_array.is_a?(Array)

      defaults_array.map do |default|
        DefaultCondition.new(default)
      end
    end
  end

  # DefaultCondition represents a conditional default setting
  class DefaultCondition
    attr_accessor :if_condition, :layout, :freeze, :ignore, :skip

    def initialize(attrs = {})
      @if_condition = attrs[:if] || attrs["if"]
      @layout = attrs[:layout] || attrs["layout"]
      @freeze = attrs.key?(:freeze) ? attrs[:freeze] : attrs["freeze"]
      @ignore = attrs.key?(:ignore) ? attrs[:ignore] : attrs["ignore"]
      @skip = attrs.key?(:skip) ? attrs[:skip] : attrs["skip"]
    end

    def evaluate(context)
      return true unless if_condition

      # CEL evaluation will be implemented in CELEvaluator
      Limner::Markdown::CELEvaluator.new.evaluate(if_condition, context)
    end

    def apply_to(slide)
      slide.layout = layout if layout
      slide.freeze = freeze unless freeze.nil?
      slide.skip = skip unless skip.nil?
    end
  end
end
