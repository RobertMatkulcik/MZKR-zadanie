# Languages and currencies the storefront offers, as chosen in the back
# office. Which languages and currencies exist at all is given by the
# application (config.i18n.available_locales, config/currencies.yml); the
# settings only narrow them down and pick the defaults.
#
# Reading is forgiving: missing, outdated or unreadable settings fall back to
# "everything enabled", so the storefront always has a language and a currency.
class ShopSettings
  KEYS = %w[locales default_locale currencies default_currency].freeze

  def self.load
    new(Setting.where(key: KEYS).pluck(:key, :value).to_h)
  rescue ActiveRecord::ActiveRecordError => error
    Rails.logger.error("Settings could not be loaded: #{error.class}: #{error.message}")
    new({})
  end

  def self.available_locales
    I18n.available_locales.map(&:to_s)
  end

  def self.available_currencies
    Currency.settings.keys
  end

  # Validates and stores the settings. Returns an error message, or nil when
  # they were saved.
  def self.update(locales:, default_locale:, currencies:, default_currency:)
    locales = Array(locales).map(&:to_s) & available_locales
    currencies = Array(currencies).map(&:to_s) & available_currencies

    return "At least one language must be enabled." if locales.empty?
    return "At least one currency must be enabled." if currencies.empty?
    return "The default language must be one of the enabled languages." unless locales.include?(default_locale.to_s)
    return "The default currency must be one of the enabled currencies." unless currencies.include?(default_currency.to_s)

    values = {
      "locales" => locales.join(","), "default_locale" => default_locale.to_s,
      "currencies" => currencies.join(","), "default_currency" => default_currency.to_s
    }

    Setting.transaction do
      values.each { |key, value| Setting.find_or_initialize_by(key: key).update!(value: value) }
    end

    nil
  end

  def initialize(values)
    @values = values
  end

  def locales
    @locales ||= (list("locales") & self.class.available_locales).presence || self.class.available_locales
  end

  def default_locale
    pick(@values["default_locale"], locales, I18n.default_locale.to_s)
  end

  def currencies
    @currencies ||= (list("currencies") & self.class.available_currencies).presence || self.class.available_currencies
  end

  def default_currency
    pick(@values["default_currency"], currencies, Currency::BASE_CODE)
  end

  private
    def list(key)
      @values[key].to_s.split(",")
    end

    # The stored value if it is still allowed, otherwise the application
    # default, otherwise the first allowed value.
    def pick(stored, allowed, fallback)
      [ stored, fallback ].find { |value| allowed.include?(value) } || allowed.first
    end
end
