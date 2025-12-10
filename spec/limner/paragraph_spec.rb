# frozen_string_literal: true

RSpec.describe Limner::Paragraph do
  describe "#initialize" do
    it "creates paragraph with default values" do
      paragraph = described_class.new
      expect(paragraph.fragments).to eq([])
      expect(paragraph.bullet).to eq(described_class::BULLET_NONE)
      expect(paragraph.nesting).to eq(0)
    end

    it "creates paragraph with fragments" do
      fragment = Limner::Fragment.new(value: "Test")
      paragraph = described_class.new(fragments: [fragment])
      expect(paragraph.fragments).to eq([fragment])
    end

    it "creates paragraph with bullet" do
      paragraph = described_class.new(bullet: described_class::BULLET_DASH, nesting: 1)
      expect(paragraph.bullet).to eq(described_class::BULLET_DASH)
      expect(paragraph.nesting).to eq(1)
    end
  end

  describe "#text" do
    it "returns concatenated fragment values" do
      fragments = [
        Limner::Fragment.new(value: "Hello"),
        Limner::Fragment.new(value: " "),
        Limner::Fragment.new(value: "World")
      ]
      paragraph = described_class.new(fragments: fragments)
      expect(paragraph.text).to eq("Hello World")
    end
  end

  describe "#empty?" do
    it "returns true for paragraph with no fragments" do
      paragraph = described_class.new
      expect(paragraph).to be_empty
    end

    it "returns true for paragraph with only empty fragments" do
      paragraph = described_class.new(fragments: [Limner::Fragment.new])
      expect(paragraph).to be_empty
    end

    it "returns false for paragraph with content" do
      paragraph = described_class.new(fragments: [Limner::Fragment.new(value: "Test")])
      expect(paragraph).not_to be_empty
    end
  end
end
