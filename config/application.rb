require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module EmployeeManagementApi
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.0

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Only loads a smaller set of middleware suitable for API only apps.
    # Middleware like session, flash, cookies can be added back manually.
    # Skip views, helpers and assets when generating a new resource.
    config.api_only = true
    config.session_store :cookie_store, key: "_qlns_session", expire_after: 60.minutes
    config.middleware.use ActionDispatch::Cookies
    config.middleware.use config.session_store, config.session_options

    #Queue Adapter
    config.active_job.queue_adapter = :sidekiq

    #turn off erorr 406 in Posman
    config.to_prepare do
    DeviseController.respond_to :json
    end

    # I18n configuration
    config.i18n.available_locales = [:en, :vi, :th, :ja, :ko]
    config.i18n.default_locale = :en
    config.i18n.fallbacks = false
  end
end
