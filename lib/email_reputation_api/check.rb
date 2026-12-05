module EmailReputationAPI
  # The answer for one email address or domain.
  #
  # verdict is :allow, :block or :review. reasons is a list of
  # :invalid_syntax, :disposable_domain, :abusive_domain, :reported_domain
  # and :unknown_tld.
  class Check
    VERDICTS = %i[allow block review].freeze
    REASONS = %i[invalid_syntax disposable_domain abusive_domain reported_domain unknown_tld].freeze

    attr_reader :verdict, :reasons, :email, :domain, :tld_known

    def self.from_h(data)
      checks = data["checks"] || {}

      new(
        verdict: data.fetch("verdict").to_sym,
        # Ignore reasons this version doesn't know about yet.
        reasons: Array(data["reasons"]).map(&:to_sym) & REASONS,
        email: data["email"],
        domain: data["domain"] && Domain.from_h(data["domain"]),
        syntax_valid: checks["syntax"] == true,
        tld_known: checks["tld"]
      )
    end

    def initialize(verdict:, reasons:, email:, domain:, syntax_valid:, tld_known:)
      @verdict = verdict
      @reasons = reasons.freeze
      @email = email
      @domain = domain
      @syntax_valid = syntax_valid
      @tld_known = tld_known
      freeze
    end

    # Turn it away: malformed, disposable, or a confirmed bot domain.
    def block? = verdict == :block

    # Suspicious but unconfirmed: hold it, add friction, or watch it.
    def review? = verdict == :review

    # Let the signup through.
    def allow? = verdict == :allow

    def disposable? = domain&.type == :disposable

    def syntax_valid? = @syntax_valid

    # check.reason?(:reported_domain)
    def reason?(reason) = reasons.include?(reason.to_sym)

    def to_h
      {
        verdict: verdict,
        reasons: reasons,
        email: email,
        domain: domain&.to_h,
        checks: { syntax: syntax_valid?, tld: tld_known }
      }
    end
  end

  # A checked domain. type is :disposable, :abusive, :personal, :business,
  # :government, :education or :unknown.
  class Domain
    TYPES = %i[disposable abusive personal business government education unknown].freeze

    attr_reader :name, :type, :listed_since

    def self.from_h(data)
      type = data["type"].to_s.to_sym
      new(name: data.fetch("name"), type: TYPES.include?(type) ? type : :unknown, listed_since: data["listed_since"])
    end

    def initialize(name:, type:, listed_since:)
      @name = name
      @type = type
      @listed_since = listed_since
      freeze
    end

    def to_h = { name: name, type: type, listed_since: listed_since }
  end
end
