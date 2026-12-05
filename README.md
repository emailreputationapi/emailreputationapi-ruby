<p align="center">
  <a href="https://emailreputationapi.com"><img src="art/era-mark.png" alt="EmailReputationAPI" width="120" height="120"></a>
</p>

# EmailReputationAPI for Ruby and Rails

[EmailReputationAPI](https://emailreputationapi.com) helps you turn away bot signups that use disposable, remailer and anonymizing email services. It checks each address against a shared, crowd-sourced list: when one member reports a bot domain and our team confirms it, every member blocks it.

This gem checks addresses from your Ruby or Rails app, gives you a `reputable` validation, and lets you report bots back to the network. It has no runtime dependencies.

## Installation

```ruby
# Gemfile
gem "emailreputationapi"
```

Start a free trial at [emailreputationapi.com](https://emailreputationapi.com), generate an API key on your dashboard, and either set it in the environment:

```bash
EMAIL_REPUTATION_API_KEY=your-api-key
```

or add it to your Rails credentials (`bin/rails credentials:edit`):

```yaml
email_reputation_api:
  api_key: your-api-key
```

To change the defaults, generate an initializer:

```bash
bin/rails generate email_reputation_api:install
```

## Block bot signups

Add the `reputable` validation wherever accounts are created:

```ruby
class User < ApplicationRecord
  validates :email, presence: true, reputable: true
end
```

The validation fails for addresses the API says to **block** (malformed addresses, disposable and remailer services, confirmed bot domains) and for ones it says to **review**. If you confirm email addresses anyway, let review verdicts through:

```ruby
validates :email, reputable: { allow_review: true }
```

Use your own message with `reputable: { message: "Please use your work email." }`. Only run it on signup with `reputable: true, on: :create`, so existing users aren't re-checked every time they save.

The default messages live under `errors.messages.email_reputation_blocked` and `errors.messages.email_reputation_unavailable`, so you can translate them in your locale files. Malformed addresses get the standard `:invalid` error.

## Check an address yourself

```ruby
check = EmailReputationAPI.check("k9vq2x@sharklasers.com")

check.verdict       # => :block
check.block?        # => true
check.review?       # => false
check.allow?        # => false
check.reasons       # => [:disposable_domain]
check.domain.type   # => :disposable
check.disposable?   # => true
```

`check` also accepts a bare domain (`EmailReputationAPI.check("sharklasers.com")`). To check many addresses at once, use `check_many`, which returns results in the same order:

```ruby
checks = EmailReputationAPI.check_many(emails)
```

### Verdicts

| Verdict | Meaning |
|---|---|
| `:allow` | Let the signup through. |
| `:block` | Turn it away: malformed, disposable, or a confirmed bot domain. |
| `:review` | Suspicious but unconfirmed: reported by several members, or an unrecognized top-level domain. Hold it, add friction, or watch it. |

### Reasons

`:invalid_syntax`, `:disposable_domain`, `:abusive_domain`, `:reported_domain`, `:unknown_tld`. Use `check.reason?(:reported_domain)` to test for one.

### Domain types

`:disposable`, `:abusive`, `:personal`, `:business`, `:government`, `:education`, `:unknown`.

## Report a bot

Spotted a bot that got through? Report the address it used, with an optional note. Our team reviews every report and classifies the domain; once confirmed, every member blocks it.

```ruby
report = EmailReputationAPI.report("jenna.m.4471@fresh-inbox.io", note: "Burst of signups from one IP range")

report.id       # => "rpt_01jf8x2k9qz3m4n5p6r7s8t9vw"
report.status   # => "pending", later "confirmed" or "rejected"

EmailReputationAPI.find_report(report.id).confirmed?
EmailReputationAPI.reports          # your reports, newest first
EmailReputationAPI.reports(page: 2)
```

During the free trial you can report 20 bots a month; paid plans are unlimited.

## Usage

```ruby
usage = EmailReputationAPI.usage

usage.plan              # => "trial", "essential", "enterprise" or "none"
usage.checks_remaining  # => 63 (nil when unlimited)
usage.resets_at         # => "2027-01-01T00:00:00+00:00"
```

## Configuration

Every setting has a default, so most apps need none of this:

```ruby
# config/initializers/email_reputation_api.rb
EmailReputationAPI.configure do |config|
  config.api_key = Rails.application.credentials.dig(:email_reputation_api, :api_key)
  config.timeout = 5          # seconds; EMAIL_REPUTATION_TIMEOUT
  config.fail_open = true     # EMAIL_REPUTATION_FAIL_OPEN
  config.cache_ttl = 3600     # seconds, 0 turns caching off; EMAIL_REPUTATION_CACHE_TTL
  config.cache = Rails.cache  # anything with read and write(key, value, expires_in:)
  config.logger = Rails.logger
end
```

Outside Rails, set `config.cache` yourself (for example `ActiveSupport::Cache::MemoryStore.new`) or results won't be cached. To use a different key for one call, build a client: `EmailReputationAPI::Client.new(api_key: "other-key").check(email)`.

## Privacy, caching and failures

- **Only domains are sent.** Verdicts depend on the domain alone, so the gem checks the part before the @ locally and never sends it to the API.
- **Malformed addresses never use a check.** They're answered locally.
- **Results are cached per domain** for an hour, so repeat signups from the same domain don't use your quota.
- **The validation fails open.** If the API can't be reached or your quota is used up, `reputable` lets the signup through and logs a warning, so an outage never blocks real customers. Set `config.fail_open = false` to fail validation instead.
- **Direct calls raise.** `EmailReputationAPI.check` and the other methods raise `EmailReputationAPI::Error` on errors. `e.code` holds the API's error code (for example `"quota_exceeded"`), `e.status` the HTTP status, `e.unavailable?` tells you whether the API couldn't be reached, and `e.quota_exceeded?` whether you're out of checks or reports.

## Testing

```bash
bundle install
bundle exec rake test
```

## Changelog

See [CHANGELOG](CHANGELOG.md).

## Security Vulnerabilities

Did I do something stupid? Please email me at wj@wjgilmore.com.

## License

The MIT License (MIT). See [License File](LICENSE.md).
