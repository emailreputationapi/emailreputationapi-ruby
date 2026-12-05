require_relative "lib/email_reputation_api/version"

Gem::Specification.new do |spec|
  spec.name = "emailreputationapi"
  spec.version = EmailReputationAPI::VERSION
  spec.authors = ["WJ Gilmore"]
  spec.email = ["emailreputationapi@wjgilmore.com"]

  spec.summary = "Block bot signups that use disposable and abusive email domains, with EmailReputationAPI."
  spec.description = "Ruby and Rails client for EmailReputationAPI: check email addresses, " \
                     "validate signups with `validates :email, reputable: true`, and report bots back to the network."
  spec.homepage = "https://emailreputationapi.com"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"

  spec.metadata = {
    "homepage_uri" => spec.homepage,
    "source_code_uri" => "https://github.com/emailreputationapi/emailreputationapi-ruby",
    "changelog_uri" => "https://github.com/emailreputationapi/emailreputationapi-ruby/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }

  spec.files = Dir["lib/**/*", "README.md", "CHANGELOG.md", "LICENSE.md"]
  spec.require_paths = ["lib"]

  # No runtime dependencies: HTTP uses Net::HTTP. Rails integration loads
  # only when Rails (or ActiveModel) is present.
end
