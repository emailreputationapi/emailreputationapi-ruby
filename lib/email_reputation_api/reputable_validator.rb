require "active_model"

I18n.load_path << File.expand_path("locale/en.yml", __dir__) if defined?(I18n)

module EmailReputationAPI
  # Fails for addresses EmailReputationAPI says to block, and (unless you pass
  # allow_review: true) for ones it says to review.
  #
  #   validates :email, presence: true, reputable: true
  #   validates :email, reputable: { allow_review: true }
  #   validates :email, reputable: { message: "Please use your work email." }
  #
  # If the API can't be reached or your quota is used up, the address passes
  # and a warning is logged (set config.fail_open = false to fail instead).
  class ReputableValidator < ActiveModel::EachValidator
    def validate_each(record, attribute, value)
      return unless value.is_a?(String) && !value.strip.empty?

      begin
        check = EmailReputationAPI.check(value)
      rescue EmailReputationAPI::Error => e
        EmailReputationAPI.configuration.logger&.warn("EmailReputationAPI check failed (#{e.code}): #{e.message}")
        add_error(record, attribute, :email_reputation_unavailable) unless EmailReputationAPI.configuration.fail_open
        return
      end

      return if check.allow? || (check.review? && options[:allow_review])

      add_error(record, attribute, check.reason?(:invalid_syntax) ? :invalid : :email_reputation_blocked)
    end

    private

    def add_error(record, attribute, type)
      record.errors.add(attribute, type, **options.slice(:message))
    end
  end
end

# `validates :email, reputable: true` looks up ReputableValidator.
ReputableValidator = EmailReputationAPI::ReputableValidator unless defined?(ReputableValidator)
