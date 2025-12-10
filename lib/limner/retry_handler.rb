# frozen_string_literal: true

module Limner
  # RetryHandler provides retry logic with exponential backoff
  class RetryHandler
    MAX_RETRIES = 10
    INITIAL_BACKOFF = 1
    MAX_BACKOFF = 30

    class << self
      attr_accessor :verbose

      def with_retry(max_retries: MAX_RETRIES, verbose: nil, &block)
        retries = 0
        backoff = INITIAL_BACKOFF
        should_log = verbose.nil? ? self.verbose : verbose

        begin
          block.call
        rescue Google::Apis::RateLimitError, Google::Apis::ServerError => e
          retries += 1

          if retries <= max_retries
            if should_log
              warn "API error (attempt #{retries}/#{max_retries}): #{e.message}"
              warn "Retrying in #{backoff} seconds..."
            end
            sleep backoff

            # Exponential backoff with jitter
            backoff = [backoff * 2 + rand, MAX_BACKOFF].min
            retry
          else
            raise Error, "Max retries (#{max_retries}) exceeded: #{e.message}"
          end
        rescue Google::Apis::ClientError => e
          # Client errors (4xx) should not be retried
          raise Error, "API client error: #{e.message}"
        rescue Google::Apis::AuthorizationError => e
          raise Error, "Authorization error: #{e.message}. Please check your credentials."
        rescue StandardError => e
          raise Error, "Unexpected error: #{e.class}: #{e.message}"
        end
      end

      def with_batch_retry(requests, batch_size: 1000, verbose: nil, &block)
        results = []

        requests.each_slice(batch_size) do |batch|
          result = with_retry(verbose: verbose) do
            block.call(batch)
          end
          results << result
        end

        results
      end
    end

    # Default to verbose in production
    self.verbose = true
  end
end
