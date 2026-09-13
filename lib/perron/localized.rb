# frozen_string_literal: true

require "perron/locales"

module Perron
  module Localized
    extend ActiveSupport::Concern

    included do
      before_action :set_locale, if: -> { Perron::Locales.enabled? }
    end

    private

    def set_locale
      I18n.locale = requested_locale || Perron::Locales.default_locale
    end

    def requested_locale
      locale = params[:locale]&.to_sym

      locale if locale && Perron::Locales.available_locales.include?(locale)
    end

    def default_url_options
      super.merge(Perron::Locales.url_options)
    end
  end
end
