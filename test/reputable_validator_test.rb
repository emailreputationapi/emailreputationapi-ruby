require "test_helper"

class Signup
  include ActiveModel::Validations

  attr_accessor :email

  def initialize(email) = @email = email
end

class ReputableValidatorTest < Minitest::Test
  include ApiHelpers

  def signup_class(**options)
    Class.new(Signup) do
      def self.name = "Signup"
      validates :email, reputable: options.empty? ? true : options
    end
  end

  def stub_check(verdict, reasons = [], type = "unknown")
    stub_request(:post, "#{BASE}/checks").to_return(json(api_result("x.com", verdict, reasons, type)))
  end

  def test_allows_good_addresses
    stub_check("allow")

    assert signup_class.new("ceo@x.com").valid?
  end

  def test_rejects_blocked_addresses
    stub_check("block", ["disposable_domain"], "disposable")
    signup = signup_class.new("bot@x.com")

    refute signup.valid?
    assert_equal ["Email can't be used to sign up. Please use a different email address"], signup.errors.full_messages
    assert_equal :email_reputation_blocked, signup.errors.details[:email].first[:error]
  end

  def test_rejects_malformed_addresses_as_invalid
    signup = signup_class.new("not an email")

    refute signup.valid?
    assert_equal ["Email is invalid"], signup.errors.full_messages
  end

  def test_rejects_review_unless_allowed
    stub_check("review", ["reported_domain"])

    refute signup_class.new("maybe@x.com").valid?
    assert signup_class(allow_review: true).new("maybe@x.com").valid?
  end

  def test_custom_message
    stub_check("block", ["abusive_domain"])
    signup = signup_class(message: "Please use your work email.").new("bot@x.com")

    refute signup.valid?
    assert_equal ["Please use your work email."], signup.errors[:email]
  end

  def test_skips_blank_values
    assert signup_class.new(nil).valid?
    assert signup_class.new("  ").valid?
    assert_not_requested :any, /.*/
  end

  def test_fails_open_when_the_api_is_unavailable
    stub_request(:post, "#{BASE}/checks").to_timeout

    assert signup_class.new("ceo@x.com").valid?
    assert_includes @log.string, "EmailReputationAPI check failed (unavailable)"
  end

  def test_can_fail_closed
    EmailReputationAPI.configure { |c| c.fail_open = false }
    stub_request(:post, "#{BASE}/checks").to_return(json({ error: { code: "quota_exceeded", message: "Out" } }, status: 429))
    signup = signup_class.new("ceo@x.com")

    refute signup.valid?
    assert_equal ["Email couldn't be verified. Please try again"], signup.errors.full_messages
  end
end
