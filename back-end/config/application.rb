# frozen_string_literal: true

require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module FamilyTreeApi
  class Application < Rails::Application
    BACKGROUND_THREADS = 1

    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.1
    config.autoload_lib(ignore: %w[assets tasks])
    config.active_storage.service_urls_expire_in = 1.day
    config.active_storage.content_types_allowed_inline += %w[image/webp]
    config.active_job.queue_adapter = ActiveJob::QueueAdapters::AsyncAdapter.new(
      min_threads: BACKGROUND_THREADS, max_threads: BACKGROUND_THREADS
    )

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
