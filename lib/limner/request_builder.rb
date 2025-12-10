# frozen_string_literal: true

module Limner
  # RequestBuilder builds Google Slides API requests
  class RequestBuilder
    def initialize(presentation)
      @presentation = presentation
      @object_id_counter = 0
    end

    def build_slide_update_requests(slide_index, slide, existing_slide)
      requests = []

      # Get slide object ID
      slide_id = existing_slide&.object_id_prop || generate_object_id

      # Update layout if needed
      if slide.layout && (!existing_slide || slide.layout != existing_slide.layout_name)
        requests << build_layout_update_request(slide_id, slide.layout)
      end

      # Clear existing content
      if existing_slide
        requests += build_clear_content_requests(existing_slide)
      end

      # Update titles
      requests += build_text_update_requests(slide_id, slide.titles, "TITLE")

      # Update subtitles
      requests += build_text_update_requests(slide_id, slide.subtitles, "SUBTITLE")

      # Update bodies
      requests += build_body_update_requests(slide_id, slide.bodies)

      # Update images
      requests += build_image_update_requests(slide_id, slide.images)

      # Update tables
      requests += build_table_update_requests(slide_id, slide.tables)

      # Update speaker notes
      if slide.speaker_note && !slide.speaker_note.empty?
        requests << build_speaker_note_request(slide_id, slide.speaker_note)
      end

      requests
    end

    def build_layout_update_request(slide_id, layout_name)
      layout = @presentation.find_layout(layout_name)
      return nil unless layout

      {
        update_slide_properties: {
          object_id: slide_id,
          slide_properties: {
            layout_object_id: layout.object_id_prop
          },
          fields: "layoutObjectId"
        }
      }
    end

    def build_clear_content_requests(slide)
      requests = []

      # Delete all shapes except placeholders
      slide.page_elements&.each do |element|
        next if element.shape&.placeholder

        requests << {
          delete_object: {
            object_id: element.object_id_prop
          }
        }
      end

      requests
    end

    def build_text_update_requests(slide_id, texts, placeholder_type)
      requests = []

      texts.each_with_index do |text, index|
        placeholder_id = find_placeholder(slide_id, placeholder_type, index)
        next unless placeholder_id

        requests << {
          delete_text: {
            object_id: placeholder_id,
            text_range: {
              type: "ALL"
            }
          }
        }

        requests << {
          insert_text: {
            object_id: placeholder_id,
            text: text,
            insertion_index: 0
          }
        }
      end

      requests
    end

    def build_body_update_requests(slide_id, bodies)
      requests = []

      bodies.each_with_index do |body, index|
        placeholder_id = find_placeholder(slide_id, "BODY", index)
        next unless placeholder_id

        # Clear existing text
        requests << {
          delete_text: {
            object_id: placeholder_id,
            text_range: {
              type: "ALL"
            }
          }
        }

        # Insert paragraphs
        insertion_index = 0
        body.paragraphs.each do |paragraph|
          # Insert text
          text = paragraph_to_text(paragraph)
          requests << {
            insert_text: {
              object_id: placeholder_id,
              text: text + "\n",
              insertion_index: insertion_index
            }
          }

          # Apply bullet style
          if paragraph.bullet != Paragraph::BULLET_NONE
            requests << build_bullet_request(
              placeholder_id,
              insertion_index,
              insertion_index + text.length,
              paragraph.bullet,
              paragraph.nesting
            )
          end

          # Apply text styles
          requests += build_text_style_requests(
            placeholder_id,
            insertion_index,
            paragraph.fragments
          )

          insertion_index += text.length + 1
        end
      end

      requests
    end

    def build_image_update_requests(slide_id, images)
      requests = []

      images.each_with_index do |image, _index|
        # Upload image to Drive and get URL
        url = upload_image_to_drive(image)
        next unless url

        # Create image on slide
        image_id = generate_object_id
        requests << {
          create_image: {
            object_id: image_id,
            url: url,
            element_properties: {
              page_object_id: slide_id,
              size: {
                width: { magnitude: 400, unit: "PT" },
                height: { magnitude: 300, unit: "PT" }
              },
              transform: {
                scale_x: 1,
                scale_y: 1,
                translate_x: 100,
                translate_y: 100,
                unit: "PT"
              }
            }
          }
        }
      end

      requests
    end

    def build_table_update_requests(slide_id, tables)
      requests = []

      tables.each do |table|
        next if table.rows.empty?

        rows = table.rows.size
        cols = table.rows.first.cells.size

        # Create table
        table_id = generate_object_id
        requests << {
          create_table: {
            object_id: table_id,
            element_properties: {
              page_object_id: slide_id,
              size: {
                width: { magnitude: 500, unit: "PT" },
                height: { magnitude: rows * 30, unit: "PT" }
              },
              transform: {
                scale_x: 1,
                scale_y: 1,
                translate_x: 50,
                translate_y: 150,
                unit: "PT"
              }
            },
            rows: rows,
            columns: cols
          }
        }

        # Populate cells
        table.rows.each_with_index do |row, row_idx|
          row.cells.each_with_index do |cell, col_idx|
            cell_id = "#{table_id}_cell_#{row_idx}_#{col_idx}"
            text = cell.text

            requests << {
              insert_text: {
                object_id: table_id,
                cell_location: {
                  row_index: row_idx,
                  column_index: col_idx
                },
                text: text,
                insertion_index: 0
              }
            }

            # Apply header style
            if cell.is_header
              requests << build_table_cell_style_request(
                table_id,
                row_idx,
                col_idx,
                bold: true
              )
            end
          end
        end
      end

      requests
    end

    def build_speaker_note_request(slide_id, note)
      {
        create_paragraph_bullets: {
          object_id: "#{slide_id}_notes",
          text_range: {
            type: "ALL"
          }
        }
      }
    end

    def build_bullet_request(object_id, start_idx, end_idx, bullet_type, nesting)
      glyph = case bullet_type
              when Paragraph::BULLET_NUMBERED
                "NUMBERED_DECIMAL_NESTED"
              else
                "BULLET_DISC_CIRCLE_SQUARE"
              end

      {
        create_paragraph_bullets: {
          object_id: object_id,
          text_range: {
            start_index: start_idx,
            end_index: end_idx,
            type: "FIXED_RANGE"
          },
          bullet_preset: glyph
        }
      }
    end

    def build_text_style_requests(object_id, base_index, fragments)
      requests = []
      index = base_index

      fragments.each do |fragment|
        length = fragment.value.length
        next if length.zero?

        style = {}
        style[:bold] = true if fragment.bold
        style[:italic] = true if fragment.italic
        style[:link] = { url: fragment.link } if fragment.link && !fragment.link.empty?

        if fragment.code
          style[:font_family] = "Courier New"
          style[:foreground_color] = {
            opaque_color: {
              rgb_color: { red: 0.2, green: 0.2, blue: 0.2 }
            }
          }
        end

        unless style.empty?
          requests << {
            update_text_style: {
              object_id: object_id,
              text_range: {
                start_index: index,
                end_index: index + length,
                type: "FIXED_RANGE"
              },
              style: style,
              fields: style.keys.join(",")
            }
          }
        end

        index += length
      end

      requests
    end

    def build_table_cell_style_request(table_id, row, col, bold: false)
      {
        update_text_style: {
          object_id: table_id,
          cell_location: {
            row_index: row,
            column_index: col
          },
          style: {
            bold: bold
          },
          fields: "bold"
        }
      }
    end

    private

    def generate_object_id
      @object_id_counter += 1
      "obj_#{Time.now.to_i}_#{@object_id_counter}"
    end

    def find_placeholder(slide_id, type, index)
      # This would query the actual slide to find placeholder IDs
      # Simplified for now
      "#{slide_id}_#{type.downcase}_#{index}"
    end

    def paragraph_to_text(paragraph)
      paragraph.fragments.map(&:value).join
    end

    def upload_image_to_drive(image)
      # Upload image to Google Drive and return public URL
      # This would be implemented with actual Drive API calls
      # For now, return nil to skip
      nil
    end
  end
end
