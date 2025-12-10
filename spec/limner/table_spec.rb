# frozen_string_literal: true

RSpec.describe Limner::Table do
  describe "#initialize" do
    it "creates table with empty rows" do
      table = described_class.new
      expect(table.rows).to eq([])
    end

    it "creates table with rows" do
      row = Limner::TableRow.new
      table = described_class.new(rows: [row])
      expect(table.rows).to eq([row])
    end
  end

  describe "#empty?" do
    it "returns true for table with no rows" do
      table = described_class.new
      expect(table).to be_empty
    end

    it "returns false for table with rows" do
      table = described_class.new(rows: [Limner::TableRow.new])
      expect(table).not_to be_empty
    end
  end
end

RSpec.describe Limner::TableRow do
  describe "#initialize" do
    it "creates row with empty cells" do
      row = described_class.new
      expect(row.cells).to eq([])
    end

    it "creates row with cells" do
      cell = Limner::TableCell.new
      row = described_class.new(cells: [cell])
      expect(row.cells).to eq([cell])
    end
  end
end

RSpec.describe Limner::TableCell do
  describe "#initialize" do
    it "creates cell with defaults" do
      cell = described_class.new
      expect(cell.fragments).to eq([])
      expect(cell.alignment).to eq(described_class::ALIGN_START)
      expect(cell.is_header).to be false
    end

    it "creates cell with custom values" do
      fragment = Limner::Fragment.new(value: "Test")
      cell = described_class.new(
        fragments: [fragment],
        alignment: described_class::ALIGN_CENTER,
        is_header: true
      )

      expect(cell.fragments).to eq([fragment])
      expect(cell.alignment).to eq(described_class::ALIGN_CENTER)
      expect(cell.is_header).to be true
    end
  end

  describe "#text" do
    it "returns concatenated fragment values" do
      fragments = [
        Limner::Fragment.new(value: "Hello"),
        Limner::Fragment.new(value: " "),
        Limner::Fragment.new(value: "World")
      ]
      cell = described_class.new(fragments: fragments)
      expect(cell.text).to eq("Hello World")
    end
  end

  describe "#==" do
    it "compares cells by content and properties" do
      fragment = Limner::Fragment.new(value: "Test")
      cell1 = described_class.new(fragments: [fragment], alignment: described_class::ALIGN_CENTER)
      cell2 = described_class.new(fragments: [fragment], alignment: described_class::ALIGN_CENTER)
      expect(cell1).to eq(cell2)
    end

    it "distinguishes between header and non-header" do
      fragment = Limner::Fragment.new(value: "Test")
      cell1 = described_class.new(fragments: [fragment], is_header: true)
      cell2 = described_class.new(fragments: [fragment], is_header: false)
      expect(cell1).not_to eq(cell2)
    end
  end
end
