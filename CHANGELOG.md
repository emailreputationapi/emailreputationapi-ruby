# Changelog

All notable changes to the `emailreputationapi` gem will be documented in this file.

## 1.0.0 - 2026-12-04

The first release.

- `EmailReputationAPI.check` returns a `Check` with a `verdict` (`:allow`, `:block` or `:review`), `reasons`, and the domain's `type`
- `EmailReputationAPI.check_many` checks many addresses with batched requests
- `EmailReputationAPI.report`, `reports` and `find_report` report bots back to the network and track them
- `EmailReputationAPI.usage` returns this month's usage
- `validates :email, reputable: true` for ActiveModel and ActiveRecord, with `allow_review` and `message` options and translatable messages
- `bin/rails generate email_reputation_api:install` creates an initializer
- The API key is read from `EMAIL_REPUTATION_API_KEY` or Rails credentials
- Only domains are sent to the API; malformed addresses are answered locally
- Results are cached per domain, in `Rails.cache` by default
- The validation fails open when the API is unavailable (`fail_open`)
- Errors raise `EmailReputationAPI::Error` with the API's error code
- No runtime dependencies; requires Ruby 3.1
