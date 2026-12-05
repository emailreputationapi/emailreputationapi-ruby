require "rails/generators"

module EmailReputationAPI
  module Generators
    # rails generate email_reputation_api:install
    class InstallGenerator < Rails::Generators::Base
      namespace "email_reputation_api:install"
      source_root File.expand_path("templates", __dir__)
      desc "Creates config/initializers/email_reputation_api.rb."

      def copy_initializer
        copy_file "initializer.rb", "config/initializers/email_reputation_api.rb"
      end
    end
  end
end
