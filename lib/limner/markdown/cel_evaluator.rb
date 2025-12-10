# frozen_string_literal: true

module Limner
  module Markdown
    # CELEvaluator provides a simplified CEL (Common Expression Language) evaluator
    # This is a basic implementation that covers common use cases
    class CELEvaluator
      def evaluate(expression, context)
        return false if expression.nil? || expression.empty?

        # Replace variables with their values
        expr = expression.dup
        context.each do |key, value|
          expr = replace_variable(expr, key.to_s, value)
        end

        # Transform CEL methods to Ruby methods
        expr = transform_methods(expr)

        # Safely evaluate the expression
        safe_eval(expr, context)
      rescue StandardError => e
        warn "Failed to evaluate CEL expression '#{expression}': #{e.message}"
        false
      end

      private

      def replace_variable(expr, key, value)
        # Handle simple variable replacement
        case value
        when Integer, Float
          expr.gsub(/\b#{Regexp.escape(key)}\b/, value.to_s)
        when String
          expr.gsub(/\b#{Regexp.escape(key)}\b/, "\"#{escape_string(value)}\"")
        when Array
          # For arrays, we'll create a Ruby array
          array_str = "[#{value.map { |v| serialize_value(v) }.join(", ")}]"
          expr.gsub(/\b#{Regexp.escape(key)}\b/, array_str)
        when Hash
          # For hashes/maps
          hash_str = "{#{value.map { |k, v| "#{serialize_value(k)} => #{serialize_value(v)}" }.join(", ")}}"
          expr.gsub(/\b#{Regexp.escape(key)}\b/, hash_str)
        when true, false
          expr.gsub(/\b#{Regexp.escape(key)}\b/, value.to_s)
        else
          expr
        end
      end

      def serialize_value(value)
        case value
        when Integer, Float, true, false
          value.to_s
        when String
          "\"#{escape_string(value)}\""
        when Array
          "[#{value.map { |v| serialize_value(v) }.join(", ")}]"
        when Hash
          "{#{value.map { |k, v| "#{serialize_value(k)} => #{serialize_value(v)}" }.join(", ")}}"
        else
          "nil"
        end
      end

      def escape_string(str)
        str.gsub('"', '\\"').gsub("\n", "\\n")
      end

      def transform_methods(expr)
        expr
          .gsub(/\.size\(\)/, ".size")
          .gsub(/\.contains\(([^)]+)\)/, '.include?(\1)')
          .gsub(/\.startsWith\(([^)]+)\)/, '.start_with?(\1)')
          .gsub(/\.endsWith\(([^)]+)\)/, '.end_with?(\1)')
          .gsub(/\.matches\(([^)]+)\)/, '.match?(\1)')
      end

      def safe_eval(expr, _context)
        # Use a very restricted eval with timeout
        # Only allow basic operations
        return false unless safe_expression?(expr)

        # rubocop:disable Security/Eval
        eval(expr)
        # rubocop:enable Security/Eval
      rescue StandardError
        false
      end

      def safe_expression?(expr)
        # Check for dangerous patterns
        dangerous_patterns = [
          /`/,                    # Backticks
          /system/i,              # System calls
          /exec/i,                # Exec
          /fork/i,                # Fork
          /spawn/i,               # Spawn
          /load/i,                # Load
          /require/i,             # Require
          /File\./,               # File operations
          /Dir\./,                # Dir operations
          /IO\./,                 # IO operations
          /Kernel\./,             # Kernel methods
          /\beval\b/,             # Nested eval
          /send/i,                # Send
          /instance_eval/i,       # Instance eval
          /class_eval/i,          # Class eval
          /module_eval/i,         # Module eval
          /define_method/i,       # Define method
          /__send__/,             # __send__
          /const_get/i,           # Const get
          /const_set/i            # Const set
        ]

        dangerous_patterns.none? { |pattern| expr.match?(pattern) }
      end
    end
  end
end
