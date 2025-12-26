# frozen_string_literal: true

module Rdeck
  module Markdown
    class CELEvaluator
      def evaluate(expression, context)
        return false if expression.nil? || expression.empty?

        expr = expression.dup
        context.each do |key, value|
          expr = replace_variable(expr, key.to_s, value)
        end

        expr = transform_methods(expr)

        safe_eval(expr, context)
      rescue StandardError => e
        warn "Failed to evaluate CEL expression '#{expression}': #{e.message}"
        false
      end

      private

      def replace_variable(expr, key, value)
        case value
        when Integer, Float
          expr.gsub(/\b#{Regexp.escape(key)}\b/, value.to_s)
        when String
          expr.gsub(/\b#{Regexp.escape(key)}\b/, "\"#{escape_string(value)}\"")
        when Array
          array_str = "[#{value.map { |v| serialize_value(v) }.join(', ')}]"
          expr.gsub(/\b#{Regexp.escape(key)}\b/, array_str)
        when Hash
          hash_str = "{#{value.map { |k, v| "#{serialize_value(k)} => #{serialize_value(v)}" }.join(', ')}}"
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
          "[#{value.map { |v| serialize_value(v) }.join(', ')}]"
        when Hash
          "{#{value.map { |k, v| "#{serialize_value(k)} => #{serialize_value(v)}" }.join(', ')}}"
        else
          'nil'
        end
      end

      def escape_string(str)
        str.gsub('"', '\\"').gsub("\n", '\\n')
      end

      def transform_methods(expr)
        expr
          .gsub('.size()', '.size')
          .gsub(/\.contains\(([^)]+)\)/, '.include?(\1)')
          .gsub(/\.startsWith\(([^)]+)\)/, '.start_with?(\1)')
          .gsub(/\.endsWith\(([^)]+)\)/, '.end_with?(\1)')
          .gsub(/\.matches\(([^)]+)\)/, '.match?(\1)')
      end

      def safe_eval(expr, _context)
        return false unless safe_expression?(expr)

        # rubocop:disable Security/Eval
        eval(expr)
        # rubocop:enable Security/Eval
      rescue StandardError
        false
      end

      def safe_expression?(expr)
        dangerous_patterns = [
          /`/,
          /system/i,
          /exec/i,
          /fork/i,
          /spawn/i,
          /load/i,
          /require/i,
          /File\./,
          /Dir\./,
          /IO\./,
          /Kernel\./,
          /\beval\b/,
          /send/i,
          /instance_eval/i,
          /class_eval/i,
          /module_eval/i,
          /define_method/i,
          /__send__/,
          /const_get/i,
          /const_set/i
        ]

        dangerous_patterns.none? { |pattern| expr.match?(pattern) }
      end
    end
  end
end
