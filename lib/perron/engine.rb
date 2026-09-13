# frozen_string_literal: true

require "perron/output_server"
require "perron/development_feed_server"
require "mata"

module Perron
  class Engine < Rails::Engine
    initializer "perron.default_url_options" do |app|
      app.config.action_controller.default_url_options = Perron.configuration.default_url_options
    end

    initializer "perron.output_server" do |app|
      app.middleware.use Perron::OutputServer if Rails.env.development?
    end

    initializer "perron.development_feed_server" do |app|
      app.middleware.use Perron::DevelopmentFeedServer if Rails.env.development?
    end

    initializer "perron.configure_hmr", after: :load_config_initializers do |app|
      if Rails.env.development? && Perron.configuration.live_reload
        app.config.middleware.insert_before(
          ActionDispatch::Static,
          Mata,
          watch: Perron.configuration.live_reload_watch_paths,
          skip: Perron.configuration.live_reload_skip_paths
        )
      end
    end

    initializer "perron.concierge", before: :add_builtin_route do |app|
      if Rails.env.development?
        app.config.after_initialize do
          app.routes.append do
            namespace :perron do
              post :run_command, to: "concierge#run_command"
            end

            root to: "perron/concierge#show" unless app.routes.named_routes.key?(:root)
          end
        end

        app.routes.finalize!
      end
    end

    initializer "perron.localized_root" do
      ActiveSupport.on_load(:after_routes_loaded) do
        next unless Perron::Locales.enabled?

        routes = Rails.application.routes
        next if routes.named_routes.key?(:localized_root)

        root_route = routes.named_routes[:root]
        controller = root_route&.defaults&.dig(:controller)
        action = root_route&.defaults&.dig(:action)
        next unless controller && action

        routes.prepend do
          get "/:locale", to: "#{controller}##{action}",
            constraints: {locale: Perron::Locales.constraint},
            as: :localized_root
        end

        Rails.application.reload_routes!
      end
    end

    initializer "perron.inflections" do
      ActiveSupport::Inflector.inflections(:en) do |inflect|
        inflect.acronym "RSS"
        inflect.acronym "Atom"
        inflect.acronym "Json"
      end
    end

    rake_tasks do
      load File.expand_path("../tasks/build.rake", __FILE__)
      load File.expand_path("../tasks/clobber.rake", __FILE__)
      load File.expand_path("../tasks/install.rake", __FILE__)
      load File.expand_path("../tasks/sync_sources.rake", __FILE__)
      load File.expand_path("../tasks/validate.rake", __FILE__)
      load File.expand_path("../tasks/deploy.rake", __FILE__)
    end
  end
end
