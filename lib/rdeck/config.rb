# frozen_string_literal: true

require 'yaml'

module Rdeck
  class Config
    attr_accessor :breaks, :defaults, :code_block_to_image_command, :folder_id, :base_presentation_id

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
        yaml = YAML.safe_load_file(config_path, permitted_classes: [Symbol], symbolize_names: true)
        config.apply_yaml(yaml)
      end
      config
    end

    def self.find_config_path(profile = nil)
      base = xdg_config_home
      suffix = profile ? "-#{profile}" : ''

      [
        File.join(base, 'rdeck', "config#{suffix}.yml"),
        File.join(base, 'rdeck', "config#{suffix}.yaml")
      ].find { |path| File.exist?(path) }
    end

    def self.xdg_config_home
      ENV.fetch('XDG_CONFIG_HOME', File.expand_path('~/.config'))
    end

    def self.xdg_data_home
      ENV.fetch('XDG_DATA_HOME', File.expand_path('~/.local/share'))
    end

    def self.xdg_state_home
      ENV.fetch('XDG_STATE_HOME', File.expand_path('~/.local/state'))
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

  class DefaultCondition
    attr_accessor :if_condition, :layout, :freeze, :ignore, :skip

    def initialize(attrs = {})
      @if_condition = fetch_attr(attrs, :if)
      @layout = fetch_attr(attrs, :layout)
      @freeze = fetch_attr(attrs, :freeze)
      @ignore = fetch_attr(attrs, :ignore)
      @skip = fetch_attr(attrs, :skip)
    end

    def evaluate(context)
      return true unless if_condition

      Rdeck::Markdown::CELEvaluator.new.evaluate(if_condition, context)
    end

    def apply_to(slide)
      slide.layout = layout if layout
      slide.freeze = freeze unless freeze.nil?
      slide.skip = skip unless skip.nil?
    end

    private

    def fetch_attr(attrs, key)
      attrs.fetch(key) { attrs[key.to_s] }
    end
  end
end
