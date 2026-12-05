require_relative "email_reputation_api/version"
require_relative "email_reputation_api/error"
require_relative "email_reputation_api/configuration"
require_relative "email_reputation_api/address"
require_relative "email_reputation_api/check"
require_relative "email_reputation_api/report"
require_relative "email_reputation_api/usage"
require_relative "email_reputation_api/client"

# EmailReputationAPI turns away bot signups that use disposable, remailer and
# anonymizing email services.
#
#   EmailReputationAPI.check("k9vq2x@sharklasers.com").block? # => true
#
# In Rails, validate signups with:
#
#   validates :email, presence: true, reputable: true
module EmailReputationAPI
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    # EmailReputationAPI.configure do |config|
    #   config.api_key = Rails.application.credentials.dig(:email_reputation_api, :api_key)
    # end
    def configure
      yield configuration
      @client = nil
      configuration
    end

    # Restore the defaults (mostly useful in tests).
    def reset!
      @configuration = nil
      @client = nil
    end

    # The shared client, built from the global configuration.
    def client
      @client ||= Client.new(configuration)
    end

    # Check an email address, or a bare domain when there's no "@".
    def check(email_or_domain) = client.check(email_or_domain)

    # Check many addresses or domains. Results come back in the same order.
    def check_many(inputs) = client.check_many(inputs)

    # Report an address a bot used to sign up, with an optional note.
    def report(email, note: nil) = client.report(email, note: note)

    # Your reports, newest first (25 per page).
    def reports(page: 1) = client.reports(page: page)

    def find_report(id) = client.find_report(id)

    # This month's usage.
    def usage = client.usage
  end
end

require_relative "email_reputation_api/reputable_validator" if defined?(ActiveModel::EachValidator)
require_relative "email_reputation_api/railtie" if defined?(Rails::Railtie)
