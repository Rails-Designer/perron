# frozen_string_literal: true

module Perron
  def self.configuration
    @configuration ||= Configuration.new
  end

  def self.configure
    yield(configuration)
  end

  class Configuration
    def initialize
      @config = ActiveSupport::OrderedOptions.new

      @config.output = "output"

      @config.mode = :standalone

      @config.live_reload = false
      @config.live_reload_watch_paths = %w[app/content app/views app/assets]
      @config.live_reload_skip_paths = %w[app/assets/builds]

      @config.exclude_from_public = %w[assets storage]
      @config.excluded_assets = %w[action_cable actioncable actiontext activestorage rails-ujs trix turbo]
      @config.allowed_extensions = %w[erb md]

      @config.view_unpublished = Rails.env.development?

      @config.default_url_options = {
        host: ENV.fetch("PERRON_HOST", "localhost:3000"),
        protocol: ENV.fetch("PERRON_PROTOCOL", "http"),
        trailing_slash: ENV.fetch("PERRON_TRAILING_SLASH", "true") == "true"
      }

      @config.markdown_options = {}

      @config.default_processors = []

      @config.search_scope = []

      @config.cache_data_sources = false

      @config.sitemap = ActiveSupport::OrderedOptions.new
      @config.sitemap.enabled = false
      @config.sitemap.priority = 0.5
      @config.sitemap.change_frequency = :monthly
      @config.sitemap.emit_priority = false
      @config.sitemap.emit_changefreq = false

      @config.i18n = ActiveSupport::OrderedOptions.new
      @config.i18n.prefix_default_locale = false

      @config.site_name = nil
      @config.site_description = nil

      @config.metadata = ActiveSupport::OrderedOptions.new
      @config.metadata.title_separator = " — "

      @config.before_build = nil
      @config.after_build = nil
    end

    def input = Rails.root.join("app", "content")

    def output
      mode.integrated? ? "public" : @config.output
    end

    def mode = @config.mode.to_s.inquiry

    def output_server_strict = @config.fetch(:output_server_strict) { mode.standalone? }

    def additional_routes
      routes = @additional_routes || (mode.integrated? ? [] : %w[root_path])

      return routes if mode.integrated?
      return routes unless Perron::Locales.enabled?
      return routes unless routes.include?("root_path")
      return routes if routes.include?("localized_root_path")

      routes + %w[localized_root_path]
    end

    def deploy
      Perron.deprecator.deprecation_warning(:deploy, "Perron.configuration.deploy is deprecated and its behavior will change in a future 1.x release (target: 1.3.0).")

      @deploy ||= ActiveSupport::OrderedOptions.new.tap do |config|
        def config.method_missing(method_name, *args, &block)
          if method_name.to_s.end_with?("=")
            super
          else
            self[method_name] ||= ActiveSupport::OrderedOptions.new
          end
        end

        def config.respond_to_missing?(method_name, include_private = false)
          !method_name.to_s.end_with?("=") || super
        end
      end
    end

    attr_writer :additional_routes

    def url
      options = Perron.configuration.default_url_options
      path = options[:trailing_slash] ? "/" : ""

      URI.join("#{options[:protocol]}://#{options[:host]}", path).to_s
    end

    def method_missing(method_name, ...)
      if @config.respond_to?(method_name)
        @config.send(method_name, ...)
      else
        super
      end
    end

    def respond_to_missing?(method_name, ...)
      @config.respond_to?(method_name, ...) || super
    end
  end
end
