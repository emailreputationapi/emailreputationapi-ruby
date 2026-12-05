require "active_model"
require "active_support"
require "active_support/cache"
require "email_reputation_api"
require "minitest/autorun"
require "webmock/minitest"
require "logger"
require "stringio"

BASE = "https://api.example.test/api/v1".freeze

module ApiHelpers
  def setup
    WebMock.disable_net_connect!
    EmailReputationAPI.reset!
    @log = StringIO.new
    EmailReputationAPI.configure do |config|
      config.api_key = "test-key"
      config.base_url = BASE
      config.cache = ActiveSupport::Cache::MemoryStore.new
      config.cache_ttl = 3600
      config.fail_open = true
      config.logger = Logger.new(@log)
    end
  end

  def teardown
    WebMock.reset!
    EmailReputationAPI.reset!
  end

  def api_result(domain, verdict = "allow", reasons = [], type = "unknown")
    {
      verdict: verdict,
      reasons: reasons,
      email: nil,
      domain: { name: domain, type: type, listed_since: type == "unknown" ? nil : "2023-07-14" },
      checks: { syntax: true, tld: true }
    }
  end

  def json(body = nil, status: 200, **fields)
    body ||= fields
    { status: status, body: JSON.generate(body), headers: { "Content-Type" => "application/json" } }
  end
end
