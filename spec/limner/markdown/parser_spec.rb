# frozen_string_literal: true

RSpec.describe Limner::Markdown::Parser do
  let(:parser) { described_class.new(".") }

  describe "#parse" do
    it "normalizes line endings" do
      content = "# Title\r\n\r\nBody"
      md = parser.parse(content)
      expect(md.contents).not_to be_empty
    end

    it "extracts frontmatter and body" do
      content = <<~MD
        ---
        presentationID: test-id
        ---
        # Slide 1
      MD

      md = parser.parse(content)
      expect(md.frontmatter).not_to be_nil
      expect(md.frontmatter.presentation_id).to eq("test-id")
      expect(md.contents.size).to eq(1)
    end

    it "splits pages by ---" do
      content = <<~MD
        # Page 1
        ---
        # Page 2
        ---
        # Page 3
      MD

      md = parser.parse(content)
      expect(md.contents.size).to eq(3)
    end

    it "does not split on --- inside code blocks" do
      content = <<~MD
        # Page 1
        ```
        ---
        this is code
        ---
        ```
        ---
        # Page 2
      MD

      md = parser.parse(content)
      expect(md.contents.size).to eq(2)
    end

    it "applies config defaults" do
      config = Limner::Config.new
      config.breaks = true

      md = parser.parse("# Test", config)
      expect(md.frontmatter.breaks).to be true
    end
  end

  describe "#split_pages" do
    it "splits content by page separator" do
      content = "Page 1\n---\nPage 2\n---\nPage 3"
      pages = parser.send(:split_pages, content)
      expect(pages.size).to eq(3)
    end

    it "preserves page separators in code blocks" do
      content = "```\n---\n```\n---\nPage 2"
      pages = parser.send(:split_pages, content)
      expect(pages.size).to eq(2)
      expect(pages.first).to include("---")
    end

    it "handles content without page separators" do
      content = "Single page content"
      pages = parser.send(:split_pages, content)
      expect(pages.size).to eq(1)
    end
  end

  describe "#extract_page_config" do
    it "extracts JSON config from HTML comments" do
      content = '<!-- {"layout": "title"} -->
# Slide'
      config, clean = parser.send(:extract_page_config, content)
      expect(config[:layout]).to eq("title")
      expect(clean).to include("# Slide")
      expect(clean).not_to include("<!--")
    end

    it "ignores non-JSON comments" do
      content = "<!-- This is a note -->
# Slide"
      config, clean = parser.send(:extract_page_config, content)
      expect(config).to be_empty
      expect(clean).to include("<!-- This is a note -->")
    end

    it "handles multiple JSON configs" do
      content = '<!-- {"layout": "title"} -->
<!-- {"freeze": true} -->
# Slide'
      config, _clean = parser.send(:extract_page_config, content)
      expect(config[:layout]).to eq("title")
      expect(config[:freeze]).to be true
    end
  end

  describe "#extract_speaker_notes" do
    it "extracts non-JSON HTML comments as speaker notes" do
      content = "<!-- This is a speaker note -->
<!-- Another note -->
# Slide"
      notes, clean = parser.send(:extract_speaker_notes, content)
      expect(notes).to include("This is a speaker note")
      expect(notes).to include("Another note")
      expect(clean).to include("# Slide")
      expect(clean).not_to include("<!--")
    end

    it "returns empty string when no notes" do
      content = "# Slide with no notes"
      notes, _clean = parser.send(:extract_speaker_notes, content)
      expect(notes).to eq("")
    end
  end
end

RSpec.describe Limner::Markdown::MarkdownDocument do
  describe "#to_slides" do
    it "converts contents to slides" do
      frontmatter = Limner::Markdown::Frontmatter.new(presentationID: "test")
      content = Limner::Markdown::Content.new
      content.titles = ["Test Title"]
      content.layout = "TITLE"

      doc = described_class.new(frontmatter: frontmatter, contents: [content])
      slides = doc.to_slides

      expect(slides.size).to eq(1)
      expect(slides.first.titles).to eq(["Test Title"])
      expect(slides.first.layout).to eq("TITLE")
    end

    it "applies defaults from frontmatter" do
      # Create frontmatter with defaults directly from hash
      frontmatter_data = {
        presentationID: "test",
        defaults: [
          { if: "page == 1", layout: "title" }
        ]
      }
      frontmatter = Limner::Markdown::Frontmatter.new(frontmatter_data)

      content = Limner::Markdown::Content.new
      content.titles = ["Page 1"]

      doc = described_class.new(frontmatter: frontmatter, contents: [content])
      slides = doc.to_slides

      expect(slides.first.layout).to eq("title")
    end

    it "handles multiple pages" do
      contents = 3.times.map do |i|
        content = Limner::Markdown::Content.new
        content.titles = ["Page #{i + 1}"]
        content
      end

      doc = described_class.new(contents: contents)
      slides = doc.to_slides

      expect(slides.size).to eq(3)
      expect(slides[1].titles).to eq(["Page 2"])
    end
  end
end
