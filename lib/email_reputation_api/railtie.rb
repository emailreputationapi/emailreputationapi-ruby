module EmailReputationAPI
  class Railtie < Rails::Railtie
    initializer "email_reputation_api.validator" do
      ActiveSupport.on_load(:active_record) { require "email_reputation_api/reputable_validator" }
      require "email_reputation_api/reputable_validator" if defined?(ActiveModel::EachValidator)
    end

    generators do
      require "generators/email_reputation_api/install_generator"
    end
  end
end
