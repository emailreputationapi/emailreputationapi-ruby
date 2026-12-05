require "json"
require "net/http"
require "uri"
require "digest"
require "openssl"

module EmailReputationAPI
  # EmailReputationAPI client.
  #
  # Only the domain of an address is ever sent to the API: verdicts depend on
  # the domain alone, so the part before the @ is syntax-checked locally and
  # never leaves your app. Results are cached per domain.
  class Client
    BATCH_SIZE = 100

    NETWORK_ERRORS = [
      IOError, SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError,
      Net::OpenTimeout, Net::ReadTimeout, Net::HTTPBadResponse, Net::ProtocolError
    ].freeze

    attr_reader :config

    # Client.new uses the global configuration; pass options to override it:
    #   Client.new(api_key: "other-key", cache_ttl: 0)
    def initialize(config = EmailReputationAPI.configuration, **overrides)
      @config = config
      @overrides = overrides
    end

    # Check an email address, or a bare domain when there's no "@".
    def check(email_or_domain)
      check_many([email_or_domain]).first
    end

    # Check many addresses or domains. Results come back in the same order.
    def check_many(inputs)
      parsed = Array(inputs).map { |input| Address.parse(input) }

      # Look up each distinct domain once: from the cache, then the API.
      # Malformed addresses are answered locally and never sent.
      domains = parsed.select(&:valid?).map(&:domain).uniq
      results = {}
      missing = []

      domains.each do |domain|
        cached = cache_read(domain)
        cached.nil? ? missing << domain : results[domain] = cached
      end

      missing.each_slice(BATCH_SIZE) do |chunk|
        fetched = if chunk.length == 1
                    [request(:post, "checks", { domain: chunk.first })]
                  else
                    request(:post, "checks/batch", { domains: chunk }).fetch("results")
                  end

        chunk.zip(fetched).each do |domain, result|
          results[domain] = result
          cache_write(domain, result)
        end
      end

      parsed.map do |address|
        address.valid? ? Check.from_h(results.fetch(address.domain).merge("email" => address.email)) : invalid(address)
      end
    end

    # Report an address a bot used to sign up, with an optional note about
    # what you saw. Only the domain is stored.
    def report(email, note: nil)
      body = { email: email }
      body[:note] = note unless note.nil?

      Report.from_h(request(:post, "reports", body))
    end

    # Your reports, newest first (25 per page).
    def reports(page: 1)
      request(:get, "reports", { page: page }).fetch("data").map { |data| Report.from_h(data) }
    end

    def find_report(id)
      Report.from_h(request(:get, "reports/#{escape(id)}"))
    end

    def usage
      Usage.from_h(request(:get, "usage"))
    end

    private

    def setting(name)
      @overrides.key?(name) ? @overrides[name] : config.public_send(name)
    end

    def request(method, path, data = {})
      uri = URI("#{setting(:base_url).to_s.chomp('/')}/#{path}")

      if method == :get
        uri.query = URI.encode_www_form(data) unless data.empty?
        req = Net::HTTP::Get.new(uri)
      else
        req = Net::HTTP::Post.new(uri)
        req["Content-Type"] = "application/json"
        req.body = JSON.generate(data)
      end

      req["Authorization"] = "Bearer #{setting(:api_key)}"
      req["Accept"] = "application/json"
      req["User-Agent"] = "emailreputationapi-ruby/#{VERSION}"

      response = begin
        Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                                            open_timeout: setting(:timeout), read_timeout: setting(:timeout),
                                            write_timeout: setting(:timeout)) do |http|
          http.request(req)
        end
      rescue *NETWORK_ERRORS => e
        raise Error.unavailable(e)
      end

      raise error(response) unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end

    def error(response)
      status = response.code.to_i
      body = begin
        JSON.parse(response.body.to_s)
      rescue JSON::ParserError
        {}
      end
      details = body.is_a?(Hash) && body["error"].is_a?(Hash) ? body["error"] : {}

      Error.new(
        details["message"] || "EmailReputationAPI returned HTTP #{status}.",
        code: details["code"] || (status >= 500 ? "server_error" : "http_error"),
        status: status
      )
    end

    def invalid(address)
      Check.new(
        verdict: :block,
        reasons: [:invalid_syntax],
        email: address.email || (address.input.include?("@") ? address.input : nil),
        domain: address.domain && Domain.new(name: address.domain, type: :unknown, listed_since: nil),
        syntax_valid: false,
        tld_known: nil
      )
    end

    def cache
      ttl = setting(:cache_ttl).to_i
      ttl.positive? ? setting(:cache) : nil
    end

    def cache_read(domain)
      cache&.read(cache_key(domain))
    end

    def cache_write(domain, result)
      cache&.write(cache_key(domain), result, expires_in: setting(:cache_ttl).to_i)
    end

    def cache_key(domain)
      "emailreputationapi:domain:#{Digest::SHA1.hexdigest(domain)}"
    end

    def escape(value)
      value.to_s.b.gsub(/[^A-Za-z0-9_.~-]/) { |char| format("%%%02X", char.ord) }
    end
  end
end
