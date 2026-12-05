EmailReputationAPI.configure do |config|
  # Your API key, from https://emailreputationapi.com/api. By default it's read
  # from ENV["EMAIL_REPUTATION_API_KEY"], then from credentials:
  #
  #   email_reputation_api:
  #     api_key: your-api-key
  #
  # config.api_key = Rails.application.credentials.dig(:email_reputation_api, :api_key)

  # Seconds to wait for the API before giving up.
  # config.timeout = 5

  # When the API can't be reached (or your quota is used up), let signups
  # through instead of failing validation. Recommended, so an outage never
  # blocks real customers. Failures are logged either way.
  # config.fail_open = true

  # Verdicts depend only on the domain, so results are cached per domain to
  # save checks. Seconds; 0 turns caching off. Uses Rails.cache by default.
  # config.cache_ttl = 3600
  # config.cache = Rails.cache
end
