require_relative "boot"
require "rails/all"
require "dsfr/assets"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module RdvInsertion
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.1

    config.autoload_paths += Rails.root.glob("app/models/concerns/validators")
    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration can go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded after loading
    # the framework and any gems in your application.

    config.time_zone = "Paris"
    config.i18n.available_locales = [:fr, :en]
    config.i18n.default_locale = :fr
    config.i18n.load_path += Rails.root.glob("config/locales/**/*.{rb,yml}")
    config.exceptions_app = routes
    config.active_storage.draw_routes = false if Rails.env.production?

    # Use Sidekiq as the ActiveJob queue adapter
    config.active_job.queue_adapter = :sidekiq
    config.active_job.default_queue_name = :within_5min

    # specify redis url
    config.x.redis_url = ENV.fetch("REDIS_URL") { "redis://localhost:6379" }

    # The following keys are generated using the following command:
    # bundle exec rails db:encryption:init
    #
    # These generated values are 32 bytes in length.
    # If you generate these yourself, the minimum lengths you should use are 12 bytes for the primary key
    # (this will be used to derive the AES 32 bytes key) and 20 bytes for the salt.
    #
    # See: https://guides.rubyonrails.org/active_record_encryption.html
    #
    config.active_record.encryption.primary_key = ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"]
    config.active_record.encryption.deterministic_key = ENV["ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY"]
    config.active_record.encryption.key_derivation_salt = ENV["ACTIVE_RECORD_KEY_DERIVATION_SALT"]
    config.active_record.encryption.extend_queries = true

    # The app generates no variant: disabled so that Rails doesn't expect an image processing gem
    config.active_storage.variant_processor = :disabled
  end
end
