module EmailReputationAPI
  # Settings, with defaults read from the environment (and, in Rails, from
  # credentials, Rails.cache and Rails.logger).
  class Configuration
    DEFAULT_BASE_URL = "https://emailreputationapi.com/api/v1".freeze

    attr_writer :api_key, :cache, :logger
    # Seconds to wait for the API before giving up.
    attr_accessor :timeout
    # Seconds to cache each domain's result; 0 turns caching off.
    attr_accessor :cache_ttl
    # When the API can't be reached (or your quota is used up), let signups
    # through instead of failing validation. Failures are logged either way.
    attr_accessor :fail_open
    attr_accessor :base_url

    def initialize
      @api_key = ENV["EMAIL_REPUTATION_API_KEY"]
      @base_url = ENV.fetch("EMAIL_REPUTATION_API_URL", DEFAULT_BASE_URL)
      @timeout = Integer(ENV.fetch("EMAIL_REPUTATION_TIMEOUT", 5))
      @cache_ttl = Integer(ENV.fetch("EMAIL_REPUTATION_CACHE_TTL", 3600))
      @fail_open = ENV.fetch("EMAIL_REPUTATION_FAIL_OPEN", "true") != "false"
    end

    # ENV["EMAIL_REPUTATION_API_KEY"], else Rails credentials
    # (email_reputation_api: { api_key: ... }).
    def api_key
      @api_key || rails_credentials_key
    end

    # Anything that responds to read(key) and write(key, value, expires_in:),
    # such as Rails.cache or an ActiveSupport::Cache store. Defaults to
    # Rails.cache in Rails, and no cache otherwise.
    def cache
      return @cache if defined?(@cache) && !@cache.nil?

      Rails.cache if defined?(Rails) && Rails.respond_to?(:cache)
    end

    # Defaults to Rails.logger in Rails.
    def logger
      return @logger if defined?(@logger) && !@logger.nil?

      Rails.logger if defined?(Rails) && Rails.respond_to?(:logger)
    end

    private

    def rails_credentials_key
      return unless defined?(Rails) && Rails.respond_to?(:application) && Rails.application

      Rails.application.credentials.dig(:email_reputation_api, :api_key)
    rescue StandardError
      nil
    end
  end
end
