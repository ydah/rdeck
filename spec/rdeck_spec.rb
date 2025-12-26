# frozen_string_literal: true

RSpec.describe Rdeck do
  it 'has a version number' do
    expect(Rdeck::VERSION).not_to be_nil
  end

  it 'defines an Error class' do
    expect(Rdeck::Error).to be < StandardError
  end
end
