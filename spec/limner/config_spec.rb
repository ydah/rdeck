# frozen_string_literal: true

RSpec.describe Limner::Config do
  describe ".load" do
    it "creates a new config with defaults" do
      config = described_class.load
      expect(config.breaks).to be false
      expect(config.defaults).to eq([])
      expect(config.code_block_to_image_command).to be_nil
    end
  end

  describe "#apply_yaml" do
    it "applies YAML configuration" do
      config = described_class.new
      yaml = {
        breaks: true,
        codeBlockToImageCommand: "code2img",
        folderID: "folder123",
        basePresentationID: "base123"
      }

      config.apply_yaml(yaml)

      expect(config.breaks).to be true
      expect(config.code_block_to_image_command).to eq("code2img")
      expect(config.folder_id).to eq("folder123")
      expect(config.base_presentation_id).to eq("base123")
    end

    it "parses defaults array" do
      config = described_class.new
      yaml = {
        defaults: [
          { if: "page == 1", layout: "title" },
          { if: "titles.size() == 0", layout: "blank" }
        ]
      }

      config.apply_yaml(yaml)

      expect(config.defaults.size).to eq(2)
      expect(config.defaults.first).to be_a(Limner::DefaultCondition)
      expect(config.defaults.first.if_condition).to eq("page == 1")
      expect(config.defaults.first.layout).to eq("title")
    end
  end

  describe ".xdg_config_home" do
    it "returns XDG_CONFIG_HOME if set" do
      allow(ENV).to receive(:fetch).with("XDG_CONFIG_HOME", anything).and_return("/custom/config")
      expect(described_class.xdg_config_home).to eq("/custom/config")
    end

    it "returns default ~/.config if not set" do
      allow(ENV).to receive(:fetch).with("XDG_CONFIG_HOME", anything).and_call_original
      expect(described_class.xdg_config_home).to include(".config")
    end
  end
end

RSpec.describe Limner::DefaultCondition do
  describe "#initialize" do
    it "parses condition attributes" do
      condition = described_class.new(
        if: "page == 1",
        layout: "title",
        freeze: true,
        skip: false
      )

      expect(condition.if_condition).to eq("page == 1")
      expect(condition.layout).to eq("title")
      expect(condition.freeze).to be true
      expect(condition.skip).to be false
    end

    it "handles string keys" do
      condition = described_class.new(
        "if" => "page == 1",
        "layout" => "title"
      )

      expect(condition.if_condition).to eq("page == 1")
      expect(condition.layout).to eq("title")
    end
  end

  describe "#apply_to" do
    it "applies settings to slide" do
      condition = described_class.new(
        layout: "title",
        freeze: true,
        skip: true
      )

      slide = Limner::Slide.new
      condition.apply_to(slide)

      expect(slide.layout).to eq("title")
      expect(slide.freeze).to be true
      expect(slide.skip).to be true
    end

    it "does not override with nil values" do
      condition = described_class.new(layout: "title")
      slide = Limner::Slide.new(freeze: true)

      condition.apply_to(slide)

      expect(slide.layout).to eq("title")
      expect(slide.freeze).to be true
    end
  end
end
