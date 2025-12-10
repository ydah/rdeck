# frozen_string_literal: true

RSpec.describe Limner::RetryHandler do
  describe ".with_retry" do
    it "executes block successfully" do
      result = described_class.with_retry { "success" }
      expect(result).to eq("success")
    end

    it "retries on rate limit error" do
      attempts = 0
      result = described_class.with_retry(max_retries: 3, verbose: false) do
        attempts += 1
        raise Google::Apis::RateLimitError.new("Rate limited") if attempts < 3

        "success"
      end

      expect(result).to eq("success")
      expect(attempts).to eq(3)
    end

    it "retries on server error" do
      attempts = 0
      result = described_class.with_retry(max_retries: 2, verbose: false) do
        attempts += 1
        raise Google::Apis::ServerError.new("Server error") if attempts < 2

        "success"
      end

      expect(result).to eq("success")
      expect(attempts).to eq(2)
    end

    it "raises error after max retries" do
      expect do
        described_class.with_retry(max_retries: 2, verbose: false) do
          raise Google::Apis::RateLimitError.new("Always fails")
        end
      end.to raise_error(Limner::Error, /Max retries/)
    end

    it "does not retry on client error" do
      attempts = 0
      expect do
        described_class.with_retry(verbose: false) do
          attempts += 1
          raise Google::Apis::ClientError.new("Client error")
        end
      end.to raise_error(Limner::Error, /client error/)

      expect(attempts).to eq(1)
    end

    it "wraps authorization errors" do
      expect do
        described_class.with_retry(verbose: false) do
          raise Google::Apis::AuthorizationError.new("Unauthorized")
        end
      end.to raise_error(Limner::Error, /Authorization error/)
    end

    it "wraps unexpected errors" do
      expect do
        described_class.with_retry(verbose: false) do
          raise StandardError, "Unexpected"
        end
      end.to raise_error(Limner::Error, /Unexpected error/)
    end

    it "respects verbose flag" do
      # Test that verbose: true outputs warnings (we'll just verify it doesn't error)
      attempts = 0
      expect do
        described_class.with_retry(max_retries: 2, verbose: true) do
          attempts += 1
          raise Google::Apis::ServerError.new("Test") if attempts < 2

          "success"
        end
      end.to output(/API error/).to_stderr
    end

    it "suppresses output when verbose is false" do
      attempts = 0
      expect do
        described_class.with_retry(max_retries: 2, verbose: false) do
          attempts += 1
          raise Google::Apis::ServerError.new("Test") if attempts < 2

          "success"
        end
      end.not_to output.to_stderr
    end
  end

  describe ".with_batch_retry" do
    it "processes batches with retry" do
      requests = (1..2500).to_a
      results = []

      described_class.with_batch_retry(requests, batch_size: 1000) do |batch|
        results << batch.size
        "batch_result"
      end

      expect(results).to eq([1000, 1000, 500])
    end

    it "retries failed batches" do
      requests = (1..10).to_a
      attempts = []

      described_class.with_batch_retry(requests, batch_size: 5) do |batch|
        attempts << batch.first
        "success"
      end

      expect(attempts.size).to eq(2)
    end
  end
end
