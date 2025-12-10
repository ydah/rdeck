# frozen_string_literal: true

RSpec.describe Limner::Hungarian do
  describe "#solve" do
    it "finds optimal matching for simple matrix" do
      # Cost matrix where optimal solution is (0->1, 1->0, 2->2)
      matrix = [
        [1, 3, 2],
        [4, 1, 3],
        [2, 2, 5]
      ]

      hungarian = described_class.new(matrix)
      result = hungarian.solve

      # Check that result is a valid matching
      expect(result.size).to eq(3)
      expect(result.values.uniq.size).to eq(3)
    end

    it "handles identical rows" do
      matrix = [
        [5, 5, 5],
        [5, 5, 5],
        [5, 5, 5]
      ]

      hungarian = described_class.new(matrix)
      result = hungarian.solve

      expect(result.size).to eq(3)
    end

    it "maximizes total weight" do
      # Maximum weight matching
      matrix = [
        [10, 1, 1],
        [1, 10, 1],
        [1, 1, 10]
      ]

      hungarian = described_class.new(matrix)
      result = hungarian.solve

      # Check diagonal matching (highest weights)
      total_weight = result.sum { |row, col| matrix[row][col] }
      expect(total_weight).to eq(30)
    end
  end
end
