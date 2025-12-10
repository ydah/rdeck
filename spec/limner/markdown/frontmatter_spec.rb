# frozen_string_literal: true

RSpec.describe Limner::Markdown::Frontmatter do
  describe ".extract" do
    it "extracts frontmatter from content" do
      content = <<~MD
        ---
        presentationID: test-id
        title: Test Presentation
        ---
        # Slide 1
      MD

      frontmatter, body = described_class.extract(content)
      expect(frontmatter.presentation_id).to eq("test-id")
      expect(frontmatter.title).to eq("Test Presentation")
      expect(body).to eq("# Slide 1\n")
    end

    it "returns nil frontmatter for content without frontmatter" do
      content = "# Slide 1\n"
      frontmatter, body = described_class.extract(content)
      expect(frontmatter).to be_nil
      expect(body).to eq(content)
    end

    it "handles frontmatter with breaks option" do
      content = <<~MD
        ---
        presentationID: test-id
        breaks: true
        ---
        # Slide 1
      MD

      frontmatter, _body = described_class.extract(content)
      expect(frontmatter.breaks).to be true
    end
  end
end
