# frozen_string_literal: true

RSpec.describe Rdeck::ActionGenerator do
  let(:generator) { described_class.new }

  describe '#generate' do
    it 'generates append action for new slides' do
      before_slides = []
      after_slides = [Rdeck::Slide.new(layout: 'TITLE', titles: ['New Slide'])]

      actions = generator.generate(before_slides, after_slides)

      append_actions = actions.select { |a| a.type == :append }
      expect(append_actions).not_to be_empty
      expect(append_actions.first.slide).to be_a(Rdeck::Slide)
    end

    it 'generates update action for changed slides' do
      before_slides = [Rdeck::Slide.new(layout: 'TITLE', titles: ['Old'])]
      after_slides = [Rdeck::Slide.new(layout: 'TITLE', titles: ['New'])]

      actions = generator.generate(before_slides, after_slides)

      expect(actions.any? { |a| a.type == :update }).to be true
    end

    it 'generates delete action for removed slides' do
      before_slides = [
        Rdeck::Slide.new(layout: 'TITLE'),
        Rdeck::Slide.new(layout: 'BLANK')
      ]
      after_slides = [Rdeck::Slide.new(layout: 'TITLE')]

      actions = generator.generate(before_slides, after_slides)

      delete_actions = actions.select { |a| a.type == :delete }
      expect(delete_actions).not_to be_empty
    end

    it 'respects freeze flag' do
      frozen_slide = Rdeck::Slide.new(layout: 'TITLE', freeze: true, titles: ['Frozen'])
      before_slides = [frozen_slide]
      after_slides = [Rdeck::Slide.new(layout: 'TITLE', titles: ['Changed'])]

      actions = generator.generate(before_slides, after_slides)

      update_actions = actions.select { |a| a.type == :update }
      expect(update_actions).to be_empty
    end

    it 'handles empty slide lists' do
      actions = generator.generate([], [])
      expect(actions).to eq([])
    end
  end

  context 'similarity calculation' do
    it 'generates optimal matching based on similarity' do
      before_slides = [
        Rdeck::Slide.new(layout: 'TITLE', titles: ['Slide A']),
        Rdeck::Slide.new(layout: 'BLANK')
      ]
      after_slides = [
        Rdeck::Slide.new(layout: 'TITLE', titles: ['Slide A Modified']),
        Rdeck::Slide.new(layout: 'BLANK')
      ]

      actions = generator.generate(before_slides, after_slides)

      update_actions = actions.select { |a| a.type == :update }
      expect(update_actions.size).to be > 0
    end

    it 'prefers exact matches over partial matches' do
      before_slides = [
        Rdeck::Slide.new(layout: 'TITLE', titles: ['Exact']),
        Rdeck::Slide.new(layout: 'TITLE', titles: ['Different'])
      ]
      after_slides = [
        Rdeck::Slide.new(layout: 'TITLE', titles: ['Exact']),
        Rdeck::Slide.new(layout: 'TITLE', titles: ['Changed'])
      ]

      actions = generator.generate(before_slides, after_slides)

      delete_actions = actions.select { |a| a.type == :delete }
      expect(delete_actions.size).to be <= 1
    end
  end
end
