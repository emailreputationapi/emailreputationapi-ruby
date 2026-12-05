module EmailReputationAPI
  # This month's usage. Limits and remaining counts are nil when unlimited.
  class Usage
    attr_reader :plan, :checks_limit, :checks_used, :checks_remaining,
                :reports_limit, :reports_used, :reports_remaining, :resets_at

    def self.from_h(data)
      new(
        plan: data.fetch("plan"),
        checks_limit: data.dig("checks", "limit"),
        checks_used: data.dig("checks", "used"),
        checks_remaining: data.dig("checks", "remaining"),
        reports_limit: data.dig("reports", "limit"),
        reports_used: data.dig("reports", "used"),
        reports_remaining: data.dig("reports", "remaining"),
        resets_at: data.fetch("resets_at")
      )
    end

    def initialize(**attributes)
      attributes.each { |name, value| instance_variable_set(:"@#{name}", value) }
      freeze
    end
  end
end
