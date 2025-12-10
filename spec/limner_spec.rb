# frozen_string_literal: true

RSpec.describe Limner do
  it "has a version number" do
    expect(Limner::VERSION).not_to be nil
  end

  it "defines an Error class" do
    expect(Limner::Error).to be < StandardError
  end
end
