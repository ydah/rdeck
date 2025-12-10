# frozen_string_literal: true

RSpec.describe Limner::Fragment do
  describe "#initialize" do
    it "creates a fragment with default values" do
      fragment = described_class.new
      expect(fragment.value).to eq("")
      expect(fragment.bold).to be false
      expect(fragment.italic).to be false
      expect(fragment.code).to be false
      expect(fragment.link).to eq("")
      expect(fragment.style_name).to eq("")
    end

    it "creates a fragment with custom values" do
      fragment = described_class.new(
        value: "Hello",
        bold: true,
        italic: true,
        code: true,
        link: "https://example.com",
        style_name: "custom"
      )
      expect(fragment.value).to eq("Hello")
      expect(fragment.bold).to be true
      expect(fragment.italic).to be true
      expect(fragment.code).to be true
      expect(fragment.link).to eq("https://example.com")
      expect(fragment.style_name).to eq("custom")
    end
  end

  describe "#==" do
    it "returns true for identical fragments" do
      fragment1 = described_class.new(value: "Test", bold: true)
      fragment2 = described_class.new(value: "Test", bold: true)
      expect(fragment1).to eq(fragment2)
    end

    it "returns false for different fragments" do
      fragment1 = described_class.new(value: "Test", bold: true)
      fragment2 = described_class.new(value: "Test", bold: false)
      expect(fragment1).not_to eq(fragment2)
    end
  end

  describe "#empty?" do
    it "returns true for empty fragment" do
      fragment = described_class.new
      expect(fragment).to be_empty
    end

    it "returns false for non-empty fragment" do
      fragment = described_class.new(value: "Test")
      expect(fragment).not_to be_empty
    end
  end
end
