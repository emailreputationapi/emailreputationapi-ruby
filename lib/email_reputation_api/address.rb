module EmailReputationAPI
  # Local syntax checks, matching the API's own rules, so malformed addresses
  # are answered without a request and only domains are ever sent.
  #
  # @api private
  module Address
    Parsed = Struct.new(:input, :email, :domain, :valid, keyword_init: true) do
      alias_method :valid?, :valid
    end

    DOMAIN = /\A(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+(?:[a-z]{2,63}|xn--[a-z0-9-]{1,59})\z/
    ATOM = "[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+".freeze
    LOCAL = /\A#{ATOM}(?:\.#{ATOM})*\z/o

    module_function

    def parse(input)
      input = input.to_s.strip

      unless input.include?("@")
        domain = domain(input)
        return Parsed.new(input: input, email: nil, domain: domain || (input.empty? ? nil : input.downcase), valid: !domain.nil?)
      end

      parts = input.split("@", -1)
      raw_domain = parts.last.downcase
      local = parts.first
      domain = parts.length == 2 ? domain(parts[1]) : nil

      valid = !domain.nil? && local_valid?(local) && (local.length + 1 + domain.length) <= 254

      Parsed.new(
        input: input,
        email: valid ? "#{local}@#{domain}" : nil,
        domain: valid ? domain : (raw_domain.empty? ? nil : raw_domain),
        valid: valid
      )
    end

    def domain(value)
      domain = value.to_s.strip.sub(/\.+\z/, "").downcase

      domain.length <= 253 && DOMAIN.match?(domain) ? domain : nil
    end

    def local_valid?(local)
      !local.empty? && local.length <= 64 && LOCAL.match?(local)
    end
  end
end
