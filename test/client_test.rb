require "test_helper"

class ClientTest < Minitest::Test
  include ApiHelpers

  def test_checks_an_email_by_sending_only_its_domain
    stub = stub_request(:post, "#{BASE}/checks")
           .with(body: { domain: "sharklasers.com" }.to_json,
                 headers: { "Authorization" => "Bearer test-key", "Content-Type" => "application/json" })
           .to_return(json(api_result("sharklasers.com", "block", ["disposable_domain"], "disposable")))

    check = EmailReputationAPI.check("k9vq2x@SharkLasers.com")

    assert_equal :block, check.verdict
    assert check.block?
    refute check.allow?
    assert check.disposable?
    assert_equal [:disposable_domain], check.reasons
    assert check.reason?(:disposable_domain)
    assert_equal "k9vq2x@sharklasers.com", check.email
    assert_equal :disposable, check.domain.type
    assert_equal "2023-07-14", check.domain.listed_since
    assert_requested stub, times: 1
    # The part before the @ never leaves the app.
    assert_not_requested :post, "#{BASE}/checks", body: /k9vq2x/
  end

  def test_checks_a_bare_domain
    stub_request(:post, "#{BASE}/checks").to_return(json(api_result("gmail.com", "allow", [], "personal")))

    check = EmailReputationAPI.check("gmail.com")

    assert check.allow?
    assert_nil check.email
    assert_equal :personal, check.domain.type
  end

  def test_answers_malformed_addresses_locally
    ["bad user@gmail.com", "a@@b.com", "nobody@", "win@.com", "localhost", "example .com", ""].each do |input|
      check = EmailReputationAPI.check(input)

      assert_equal :block, check.verdict, input
      assert_equal [:invalid_syntax], check.reasons, input
      refute check.syntax_valid?, input
    end

    assert_not_requested :any, /.*/
  end

  def test_caches_results_per_domain
    stub = stub_request(:post, "#{BASE}/checks").to_return(json(api_result("acme.com", "allow", [], "business")))

    EmailReputationAPI.check("ceo@acme.com")
    second = EmailReputationAPI.check("cfo@ACME.com")

    assert_equal "cfo@acme.com", second.email
    assert_equal :business, second.domain.type
    assert_requested stub, times: 1
  end

  def test_caching_can_be_turned_off
    EmailReputationAPI.configure { |c| c.cache_ttl = 0 }
    stub = stub_request(:post, "#{BASE}/checks").to_return(json(api_result("acme.com")))

    2.times { EmailReputationAPI.check("ceo@acme.com") }

    assert_requested stub, times: 2
  end

  def test_works_without_a_cache
    EmailReputationAPI.configure { |c| c.cache = nil }
    stub_request(:post, "#{BASE}/checks").to_return(json(api_result("acme.com")))

    assert EmailReputationAPI.check("ceo@acme.com").allow?
  end

  def test_check_many_batches_distinct_domains_and_keeps_order
    stub = stub_request(:post, "#{BASE}/checks/batch")
           .with(body: { domains: %w[gmail.com sharklasers.com] }.to_json)
           .to_return(json(results: [api_result("gmail.com", "allow", [], "personal"),
                                     api_result("sharklasers.com", "block", ["disposable_domain"], "disposable")]))

    checks = EmailReputationAPI.check_many(["a@gmail.com", "nope", "b@sharklasers.com", "c@Gmail.com"])

    assert_equal %i[allow block block allow], checks.map(&:verdict)
    assert_equal [:invalid_syntax], checks[1].reasons
    assert_equal "c@gmail.com", checks[3].email
    assert_requested stub, times: 1
  end

  def test_check_many_splits_large_batches
    domains = (1..150).map { |i| "d#{i}.com" }
    stub_request(:post, "#{BASE}/checks/batch").to_return do |request|
      json(results: JSON.parse(request.body)["domains"].map { |d| api_result(d) })
    end

    checks = EmailReputationAPI.check_many(domains.map { |d| "x@#{d}" })

    assert_equal 150, checks.length
    assert_equal "d150.com", checks.last.domain.name
    assert_requested :post, "#{BASE}/checks/batch", times: 2
  end

  def test_check_many_uses_the_cache_for_known_domains
    stub_request(:post, "#{BASE}/checks").to_return(json(api_result("acme.com")))
    EmailReputationAPI.check("a@acme.com")
    stub = stub_request(:post, "#{BASE}/checks").with(body: { domain: "new.com" }.to_json).to_return(json(api_result("new.com")))

    EmailReputationAPI.check_many(["b@acme.com", "c@new.com"])

    assert_requested stub, times: 1
  end

  def test_ignores_unknown_reasons_and_domain_types
    stub_request(:post, "#{BASE}/checks").to_return(json(api_result("x.com", "review", %w[reported_domain brand_new], "brand_new")))

    check = EmailReputationAPI.check("x.com")

    assert check.review?
    assert_equal [:reported_domain], check.reasons
    assert_equal :unknown, check.domain.type
  end

  def test_raises_api_errors_with_their_code
    stub_request(:post, "#{BASE}/checks")
      .to_return(json({ error: { code: "quota_exceeded", message: "You've used all 100 checks." } }, status: 429))

    error = assert_raises(EmailReputationAPI::Error) { EmailReputationAPI.check("a@acme.com") }

    assert_equal "quota_exceeded", error.code
    assert_equal 429, error.status
    assert_equal "You've used all 100 checks.", error.message
    assert error.quota_exceeded?
    refute error.unavailable?
  end

  def test_server_errors_without_a_body_are_unavailable
    stub_request(:post, "#{BASE}/checks").to_return(status: 502, body: "<html>Bad gateway</html>")

    error = assert_raises(EmailReputationAPI::Error) { EmailReputationAPI.check("a@acme.com") }

    assert_equal "server_error", error.code
    assert error.unavailable?
  end

  def test_connection_failures_are_unavailable
    stub_request(:post, "#{BASE}/checks").to_timeout

    error = assert_raises(EmailReputationAPI::Error) { EmailReputationAPI.check("a@acme.com") }

    assert_equal "unavailable", error.code
    assert error.unavailable?
  end

  def test_reports_a_bot
    stub_request(:post, "#{BASE}/reports")
      .with(body: { email: "jenna@fresh-inbox.io", note: "Burst of signups" }.to_json)
      .to_return(json({ id: "rpt_1", domain: "fresh-inbox.io", status: "pending", note: "Burst of signups",
                        created_at: "2026-12-04T00:00:00+00:00", reviewed_at: nil }, status: 202))

    report = EmailReputationAPI.report("jenna@fresh-inbox.io", note: "Burst of signups")

    assert_equal "rpt_1", report.id
    assert report.pending?
    refute report.confirmed?
  end

  def test_reports_without_a_note_omit_it
    stub = stub_request(:post, "#{BASE}/reports").with(body: { email: "a@b.io" }.to_json)
                                                 .to_return(json({ id: "rpt_2", domain: "b.io", status: "confirmed" }))

    assert EmailReputationAPI.report("a@b.io").confirmed?
    assert_requested stub
  end

  def test_lists_and_finds_reports
    stub_request(:get, "#{BASE}/reports?page=2")
      .to_return(json(data: [{ id: "rpt_1", domain: "a.io", status: "rejected" }], links: {}, meta: {}))
    stub_request(:get, "#{BASE}/reports/rpt%2F1").to_return(json({ id: "rpt/1", domain: "a.io", status: "confirmed" }))

    reports = EmailReputationAPI.reports(page: 2)

    assert_equal ["rpt_1"], reports.map(&:id)
    assert reports.first.rejected?
    assert EmailReputationAPI.find_report("rpt/1").confirmed?
  end

  def test_usage
    stub_request(:get, "#{BASE}/usage").to_return(json(
      plan: "trial",
      checks: { limit: 100, used: 37, remaining: 63 },
      reports: { limit: 20, used: 1, remaining: 19 },
      resets_at: "2027-01-01T00:00:00+00:00"
    ))

    usage = EmailReputationAPI.usage

    assert_equal "trial", usage.plan
    assert_equal 63, usage.checks_remaining
    assert_equal 19, usage.reports_remaining
    assert_equal "2027-01-01T00:00:00+00:00", usage.resets_at
  end

  def test_client_overrides
    stub = stub_request(:get, "#{BASE}/usage").with(headers: { "Authorization" => "Bearer other-key" })
                                              .to_return(json(plan: "essential", checks: {}, reports: {}, resets_at: "x"))

    EmailReputationAPI::Client.new(api_key: "other-key").usage

    assert_requested stub
  end

  def test_reads_settings_from_the_environment
    EmailReputationAPI.reset!
    ENV["EMAIL_REPUTATION_API_KEY"] = "env-key"
    ENV["EMAIL_REPUTATION_FAIL_OPEN"] = "false"

    config = EmailReputationAPI.configuration

    assert_equal "env-key", config.api_key
    refute config.fail_open
    assert_equal "https://emailreputationapi.com/api/v1", config.base_url
  ensure
    ENV.delete("EMAIL_REPUTATION_API_KEY")
    ENV.delete("EMAIL_REPUTATION_FAIL_OPEN")
  end
end
