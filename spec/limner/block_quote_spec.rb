# frozen_string_literal: true

RSpec.describe Limner::BlockQuote do
  describe "#initialize" do
    it "creates block quote with empty paragraphs" do
      quote = described_class.new
      expect(quote.paragraphs).to eq([])
      expect(quote.nesting).to eq(0)
    end

    it "creates block quote with paragraphs and nesting" do
      paragraph = Limner::Paragraph.new(fragments: [Limner::Fragment.new(value: "Quote")])
      quote = described_class.new(paragraphs: [paragraph], nesting: 1)

      expect(quote.paragraphs).to eq([paragraph])
      expect(quote.nesting).to eq(1)
    end
  end

  describe "#text" do
    it "returns concatenated paragraph text" do
      paragraphs = [
        Limner::Paragraph.new(fragments: [Limner::Fragment.new(value: "Line 1")]),
        Limner::Paragraph.new(fragments: [Limner::Fragment.new(value: "Line 2")])
      ]
      quote = described_class.new(paragraphs: paragraphs)
      expect(quote.text).to eq("Line 1\nLine 2")
    end
  end

  describe "#empty?" do
    it "returns true for empty block quote" do
      quote = described_class.new
      expect(quote).to be_empty
    end

    it "returns false for block quote with content" do
      paragraph = Limner::Paragraph.new(fragments: [Limner::Fragment.new(value: "Quote")])
      quote = described_class.new(paragraphs: [paragraph])
      expect(quote).not_to be_empty
    end
  end

  describe "#==" do
    it "compares block quotes by paragraphs and nesting" do
      paragraph = Limner::Paragraph.new(fragments: [Limner::Fragment.new(value: "Quote")])
      quote1 = described_class.new(paragraphs: [paragraph], nesting: 1)
      quote2 = described_class.new(paragraphs: [paragraph], nesting: 1)
      expect(quote1).to eq(quote2)
    end

    it "distinguishes different nesting levels" do
      paragraph = Limner::Paragraph.new(fragments: [Limner::Fragment.new(value: "Quote")])
      quote1 = described_class.new(paragraphs: [paragraph], nesting: 1)
      quote2 = described_class.new(paragraphs: [paragraph], nesting: 2)
      expect(quote1).not_to eq(quote2)
    end
  end
end
