# frozen_string_literal: true

module Limner
  # Hungarian algorithm implementation for optimal assignment problem
  # This finds the maximum weighted matching in a bipartite graph
  class Hungarian
    def initialize(cost_matrix)
      @original_matrix = cost_matrix
      @n = cost_matrix.size
      @matrix = deep_copy(cost_matrix)
      @marked_rows = Array.new(@n, false)
      @marked_cols = Array.new(@n, false)
      @starred = Array.new(@n) { Array.new(@n, false) }
      @primed = Array.new(@n) { Array.new(@n, false) }
    end

    def solve
      # For maximum weight matching, convert to minimum cost by negating
      negate_matrix!

      # Step 1: Subtract row minimums
      subtract_row_minimums!

      # Step 2: Subtract column minimums
      subtract_column_minimums!

      # Step 3: Cover zeros with minimum number of lines
      loop do
        clear_marks!
        star_zeros!

        if count_starred_zeros == @n
          break
        end

        cover_columns!

        loop do
          row, col = find_uncovered_zero
          if row.nil?
            # No uncovered zero found, adjust matrix
            adjust_matrix!
            next
          end

          @primed[row][col] = true

          star_col = find_star_in_row(row)
          if star_col.nil?
            # No star in row, augment path
            augment_path(row, col)
            clear_primes!
            break
          else
            @marked_rows[row] = true
            @marked_cols[star_col] = false
          end
        end

        break if count_starred_zeros == @n
      end

      # Extract solution
      extract_solution
    end

    private

    def deep_copy(matrix)
      matrix.map(&:dup)
    end

    def negate_matrix!
      @n.times do |i|
        @n.times do |j|
          @matrix[i][j] = -@matrix[i][j]
        end
      end
    end

    def subtract_row_minimums!
      @n.times do |i|
        min = @matrix[i].min
        @n.times do |j|
          @matrix[i][j] -= min
        end
      end
    end

    def subtract_column_minimums!
      @n.times do |j|
        min = @n.times.map { |i| @matrix[i][j] }.min
        @n.times do |i|
          @matrix[i][j] -= min
        end
      end
    end

    def clear_marks!
      @marked_rows.fill(false)
      @marked_cols.fill(false)
    end

    def star_zeros!
      @n.times do |i|
        @n.times do |j|
          next unless @matrix[i][j].zero?
          next if row_has_star?(i) || col_has_star?(j)

          @starred[i][j] = true
        end
      end
    end

    def row_has_star?(row)
      @starred[row].any?
    end

    def col_has_star?(col)
      @n.times.any? { |i| @starred[i][col] }
    end

    def count_starred_zeros
      @starred.flatten.count(true)
    end

    def cover_columns!
      @n.times do |j|
        @marked_cols[j] = true if col_has_star?(j)
      end
    end

    def find_uncovered_zero
      @n.times do |i|
        next if @marked_rows[i]

        @n.times do |j|
          next if @marked_cols[j]

          return [i, j] if @matrix[i][j].zero?
        end
      end
      nil
    end

    def find_star_in_row(row)
      @n.times do |j|
        return j if @starred[row][j]
      end
      nil
    end

    def find_prime_in_row(row)
      @n.times do |j|
        return j if @primed[row][j]
      end
      nil
    end

    def find_star_in_col(col)
      @n.times do |i|
        return i if @starred[i][col]
      end
      nil
    end

    def augment_path(row, col)
      path = [[row, col]]

      loop do
        star_row = find_star_in_col(path.last[1])
        break if star_row.nil?

        path << [star_row, path.last[1]]

        prime_col = find_prime_in_row(star_row)
        path << [star_row, prime_col]
      end

      # Augment: star primes, unstar stars
      path.each_with_index do |(r, c), idx|
        if idx.even?
          @starred[r][c] = true
        else
          @starred[r][c] = false
        end
      end
    end

    def clear_primes!
      @n.times do |i|
        @n.times do |j|
          @primed[i][j] = false
        end
      end
    end

    def adjust_matrix!
      # Find minimum uncovered value
      min = Float::INFINITY
      @n.times do |i|
        next if @marked_rows[i]

        @n.times do |j|
          next if @marked_cols[j]

          min = @matrix[i][j] if @matrix[i][j] < min
        end
      end

      # Subtract from uncovered, add to double-covered
      @n.times do |i|
        @n.times do |j|
          if @marked_rows[i] && @marked_cols[j]
            @matrix[i][j] += min
          elsif !@marked_rows[i] && !@marked_cols[j]
            @matrix[i][j] -= min
          end
        end
      end
    end

    def extract_solution
      solution = {}
      @n.times do |i|
        @n.times do |j|
          solution[i] = j if @starred[i][j]
        end
      end
      solution
    end
  end
end
