# frozen_string_literal: true

RSpec.describe Rdeck::Body do
  describe '#initialize' do
    it 'creates body with empty paragraphs' do
      body = described_class.new
      expect(body.paragraphs).to eq([])
    end

    it 'creates body with paragraphs' do
      paragraph = Rdeck::Paragraph.new(fragments: [Rdeck::Fragment.new(value: 'Test')])
      body = described_class.new(paragraphs: [paragraph])
      expect(body.paragraphs).to eq([paragraph])
    end
  end

  describe '#text' do
    it 'returns concatenated paragraph text' do
      paragraphs = [
        Rdeck::Paragraph.new(fragments: [Rdeck::Fragment.new(value: 'Line 1')]),
        Rdeck::Paragraph.new(fragments: [Rdeck::Fragment.new(value: 'Line 2')])
      ]
      body = described_class.new(paragraphs: paragraphs)
      expect(body.text).to eq("Line 1\nLine 2")
    end

    it 'returns empty string for empty body' do
      body = described_class.new
      expect(body.text).to eq('')
    end
  end

  describe '#empty?' do
    it 'returns true for body with no paragraphs' do
      body = described_class.new
      expect(body).to be_empty
    end

    it 'returns true for body with only empty paragraphs' do
      body = described_class.new(paragraphs: [Rdeck::Paragraph.new])
      expect(body).to be_empty
    end

    it 'returns false for body with content' do
      paragraph = Rdeck::Paragraph.new(fragments: [Rdeck::Fragment.new(value: 'Test')])
      body = described_class.new(paragraphs: [paragraph])
      expect(body).not_to be_empty
    end
  end

  describe '#==' do
    it 'returns true for identical bodies' do
      paragraph = Rdeck::Paragraph.new(fragments: [Rdeck::Fragment.new(value: 'Test')])
      body1 = described_class.new(paragraphs: [paragraph])
      body2 = described_class.new(paragraphs: [paragraph])
      expect(body1).to eq(body2)
    end

    it 'returns false for different bodies' do
      body1 = described_class.new(paragraphs: [Rdeck::Paragraph.new(fragments: [Rdeck::Fragment.new(value: 'A')])])
      body2 = described_class.new(paragraphs: [Rdeck::Paragraph.new(fragments: [Rdeck::Fragment.new(value: 'B')])])
      expect(body1).not_to eq(body2)
    end
  end
end
