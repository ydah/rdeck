# frozen_string_literal: true

RSpec.describe Rdeck::Slide do
  describe '#initialize' do
    it 'creates slide with default values' do
      slide = described_class.new
      expect(slide.layout).to eq('')
      expect(slide.freeze).to be false
      expect(slide.skip).to be false
      expect(slide.titles).to eq([])
      expect(slide.bodies).to eq([])
    end

    it 'creates slide with custom values' do
      slide = described_class.new(
        layout: 'TITLE_AND_BODY',
        freeze: true,
        titles: ['Test Title']
      )
      expect(slide.layout).to eq('TITLE_AND_BODY')
      expect(slide.freeze).to be true
      expect(slide.titles).to eq(['Test Title'])
    end
  end

  describe '#==' do
    it 'returns true for identical slides' do
      slide1 = described_class.new(
        layout: 'TITLE',
        titles: ['Test']
      )
      slide2 = described_class.new(
        layout: 'TITLE',
        titles: ['Test']
      )
      expect(slide1).to eq(slide2)
    end

    it 'returns false for different slides' do
      slide1 = described_class.new(layout: 'TITLE')
      slide2 = described_class.new(layout: 'BLANK')
      expect(slide1).not_to eq(slide2)
    end
  end

  describe '#empty?' do
    it 'returns true for empty slide' do
      slide = described_class.new
      expect(slide).to be_empty
    end

    it 'returns false for slide with title' do
      slide = described_class.new(titles: ['Test'])
      expect(slide).not_to be_empty
    end

    it 'returns false for slide with body' do
      body = Rdeck::Body.new(paragraphs: [
                               Rdeck::Paragraph.new(fragments: [
                                                      Rdeck::Fragment.new(value: 'Test')
                                                    ])
                             ])
      slide = described_class.new(bodies: [body])
      expect(slide).not_to be_empty
    end
  end
end
