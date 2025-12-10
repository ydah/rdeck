# frozen_string_literal: true

RSpec.describe Limner::Markdown::CELEvaluator do
  let(:evaluator) { described_class.new }

  describe "#evaluate" do
    it "evaluates simple equality" do
      result = evaluator.evaluate("page == 1", { page: 1 })
      expect(result).to be true
    end

    it "evaluates inequality" do
      result = evaluator.evaluate("page == 1", { page: 2 })
      expect(result).to be false
    end

    it "evaluates greater than" do
      result = evaluator.evaluate("page > 5", { page: 10 })
      expect(result).to be true
    end

    it "evaluates less than" do
      result = evaluator.evaluate("page < 5", { page: 3 })
      expect(result).to be true
    end

    it "evaluates array size" do
      result = evaluator.evaluate("titles.size == 2", { titles: ["A", "B"] })
      expect(result).to be true
    end

    it "evaluates string contains" do
      result = evaluator.evaluate('speakerNote.include?("TODO")', { speakerNote: "TODO: Fix this" })
      expect(result).to be true
    end

    it "handles method transformations" do
      result = evaluator.evaluate("titles.size() == 1", { titles: ["Test"] })
      expect(result).to be true
    end

    it "handles contains() transformation" do
      result = evaluator.evaluate('text.contains("foo")', { text: "foobar" })
      expect(result).to be true
    end

    it "returns false for invalid expressions" do
      result = evaluator.evaluate("invalid syntax!", {})
      expect(result).to be false
    end

    it "returns false for nil expression" do
      result = evaluator.evaluate(nil, {})
      expect(result).to be false
    end

    it "returns false for empty expression" do
      result = evaluator.evaluate("", {})
      expect(result).to be false
    end

    it "handles complex boolean logic" do
      result = evaluator.evaluate("page == 1 && titles.size > 0", { page: 1, titles: ["Test"] })
      expect(result).to be true
    end

    it "handles OR logic" do
      result = evaluator.evaluate("page == 1 || page == 2", { page: 2 })
      expect(result).to be true
    end
  end

  describe "#safe_expression?" do
    it "rejects dangerous patterns" do
      dangerous_expressions = [
        "`rm -rf /`",
        "system('ls')",
        "File.read('secret')",
        "eval('code')",
        "__send__(:method)"
      ]

      dangerous_expressions.each do |expr|
        result = evaluator.send(:safe_expression?, expr)
        expect(result).to be(false), "Should reject: #{expr}"
      end
    end

    it "accepts safe expressions" do
      safe_expressions = [
        "page == 1",
        "titles.size > 0",
        "text.include?('foo')",
        "page > 5 && page < 10"
      ]

      safe_expressions.each do |expr|
        result = evaluator.send(:safe_expression?, expr)
        expect(result).to be(true), "Should accept: #{expr}"
      end
    end
  end
end
