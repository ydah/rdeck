# frozen_string_literal: true

module Limner
  # Table represents a table structure
  class Table
    attr_accessor :rows

    def initialize(rows: [])
      @rows = rows
    end

    def ==(other)
      return false unless other.is_a?(Table)

      rows == other.rows
    end

    def empty?
      rows.empty?
    end
  end

  # TableRow represents a single row in a table
  class TableRow
    attr_accessor :cells

    def initialize(cells: [])
      @cells = cells
    end

    def ==(other)
      return false unless other.is_a?(TableRow)

      cells == other.cells
    end
  end

  # TableCell represents a single cell in a table
  class TableCell
    ALIGN_START = "START"
    ALIGN_CENTER = "CENTER"
    ALIGN_END = "END"

    attr_accessor :fragments, :alignment, :is_header

    def initialize(fragments: [], alignment: ALIGN_START, is_header: false)
      @fragments = fragments
      @alignment = alignment
      @is_header = is_header
    end

    def ==(other)
      return false unless other.is_a?(TableCell)

      fragments == other.fragments &&
        alignment == other.alignment &&
        is_header == other.is_header
    end

    def text
      fragments.map(&:value).join
    end
  end
end
