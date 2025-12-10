# frozen_string_literal: true

module Limner
  # SlideExtractor extracts slide data from Google Slides presentation
  class SlideExtractor
    def initialize(presentation_data)
      @presentation = presentation_data
    end

    def extract_slides
      return [] unless @presentation.slides

      @presentation.slides.map do |slide_data|
        extract_slide(slide_data)
      end
    end

    private

    def extract_slide(slide_data)
      slide = Slide.new

      # Extract layout
      if slide_data.slide_properties&.layout_object_id
        layout = find_layout(slide_data.slide_properties.layout_object_id)
        slide.layout = layout&.layout_properties&.display_name || ""
      end

      # Extract content from page elements
      slide_data.page_elements&.each do |element|
        process_element(slide, element)
      end

      # Extract speaker notes
      if slide_data.slide_properties&.notes_page
        slide.speaker_note = extract_speaker_notes(slide_data.slide_properties.notes_page)
      end

      slide
    end

    def process_element(slide, element)
      return unless element.shape

      shape = element.shape

      # Check if it's a placeholder
      if shape.placeholder
        process_placeholder(slide, shape)
      elsif shape.shape_type == "TEXT_BOX"
        process_text_box(slide, shape)
      end

      # Process images
      if element.image
        process_image(slide, element.image)
      end

      # Process tables
      if element.table
        process_table(slide, element.table)
      end
    end

    def process_placeholder(slide, shape)
      return unless shape.text

      placeholder_type = shape.placeholder.type
      text = extract_text(shape.text)

      case placeholder_type
      when "TITLE", "CENTERED_TITLE"
        slide.titles << text unless text.empty?
        slide.title_bodies << extract_body(shape.text)
      when "SUBTITLE"
        slide.subtitles << text unless text.empty?
        slide.subtitle_bodies << extract_body(shape.text)
      when "BODY"
        slide.bodies << extract_body(shape.text) unless text.empty?
      end
    end

    def process_text_box(slide, shape)
      return unless shape.text

      body = extract_body(shape.text)
      slide.bodies << body unless body.empty?
    end

    def process_image(slide, image)
      # Extract image URL and download
      return unless image.content_url

      begin
        downloaded_image = Image.new(image.content_url, from_markdown: false)
        slide.images << downloaded_image
      rescue StandardError => e
        warn "Failed to process image: #{e.message}"
      end
    end

    def process_table(slide, table_data)
      return unless table_data.table_rows

      rows = table_data.table_rows.map do |row_data|
        cells = row_data.table_cells.map do |cell_data|
          fragments = extract_fragments(cell_data.text) if cell_data.text
          TableCell.new(
            fragments: fragments || [],
            alignment: TableCell::ALIGN_START,
            is_header: false
          )
        end
        TableRow.new(cells: cells)
      end

      table = Table.new(rows: rows)
      slide.tables << table
    end

    def extract_text(text_content)
      return "" unless text_content&.text_elements

      text_content.text_elements.map do |element|
        element.text_run&.content || ""
      end.join
    end

    def extract_body(text_content)
      paragraphs = []
      return Body.new(paragraphs: paragraphs) unless text_content&.text_elements

      current_paragraph_fragments = []
      current_bullet = Paragraph::BULLET_NONE
      current_nesting = 0

      text_content.text_elements.each do |element|
        if element.paragraph_marker
          # End of paragraph
          unless current_paragraph_fragments.empty?
            paragraphs << Paragraph.new(
              fragments: current_paragraph_fragments,
              bullet: current_bullet,
              nesting: current_nesting
            )
            current_paragraph_fragments = []
          end

          # Extract bullet info
          marker = element.paragraph_marker
          if marker.bullet
            current_bullet = marker.bullet.list_id ? Paragraph::BULLET_DASH : Paragraph::BULLET_NONE
            current_nesting = marker.bullet.nesting_level || 0
          else
            current_bullet = Paragraph::BULLET_NONE
            current_nesting = 0
          end
        elsif element.text_run
          # Add fragment
          fragment = text_run_to_fragment(element.text_run)
          current_paragraph_fragments << fragment
        end
      end

      # Add last paragraph if any
      unless current_paragraph_fragments.empty?
        paragraphs << Paragraph.new(
          fragments: current_paragraph_fragments,
          bullet: current_bullet,
          nesting: current_nesting
        )
      end

      Body.new(paragraphs: paragraphs)
    end

    def extract_fragments(text_content)
      fragments = []
      return fragments unless text_content&.text_elements

      text_content.text_elements.each do |element|
        next unless element.text_run

        fragment = text_run_to_fragment(element.text_run)
        fragments << fragment
      end

      fragments
    end

    def text_run_to_fragment(text_run)
      style = text_run.style || {}

      Fragment.new(
        value: text_run.content || "",
        bold: style.bold || false,
        italic: style.italic || false,
        link: style.link&.url || "",
        code: is_code_style?(style),
        style_name: ""
      )
    end

    def is_code_style?(style)
      return false unless style.font_family

      # Detect monospace fonts
      monospace_fonts = ["Courier New", "Courier", "Monaco", "Consolas", "Menlo"]
      monospace_fonts.any? { |font| style.font_family.include?(font) }
    end

    def extract_speaker_notes(notes_page)
      return "" unless notes_page.page_elements

      notes_page.page_elements.map do |element|
        next unless element.shape&.text

        extract_text(element.shape.text)
      end.compact.join("\n")
    end

    def find_layout(layout_id)
      @presentation.layouts&.find { |l| l.object_id_prop == layout_id }
    end
  end
end
