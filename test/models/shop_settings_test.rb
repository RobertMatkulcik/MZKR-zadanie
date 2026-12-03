require "test_helper"

class ShopSettingsTest < ActiveSupport::TestCase
  def save(**overrides)
    ShopSettings.update(**{ locales: %w[en sk], default_locale: "en", currencies: %w[EUR CZK], default_currency: "EUR" }.merge(overrides))
  end

  test "everything is enabled when nothing is stored" do
    settings = ShopSettings.load

    assert_equal %w[en sk], settings.locales
    assert_equal "en", settings.default_locale
    assert_equal %w[EUR CZK], settings.currencies
    assert_equal "EUR", settings.default_currency
  end

  test "stores and loads the chosen languages and currencies" do
    assert_nil save(locales: %w[sk], default_locale: "sk", currencies: %w[CZK], default_currency: "CZK")

    settings = ShopSettings.load
    assert_equal %w[sk], settings.locales
    assert_equal "sk", settings.default_locale
    assert_equal %w[CZK], settings.currencies
    assert_equal "CZK", settings.default_currency
  end

  test "requires at least one language and one currency" do
    assert_equal "At least one language must be enabled.", save(locales: [])
    assert_equal "At least one language must be enabled.", save(locales: nil)
    assert_equal "At least one currency must be enabled.", save(currencies: [])
    assert_equal 0, Setting.count
  end

  test "the defaults must be among the enabled values" do
    assert_match(/default language/, save(locales: %w[sk], default_locale: "en"))
    assert_match(/default currency/, save(currencies: %w[EUR], default_currency: "CZK"))
    assert_equal 0, Setting.count
  end

  test "unknown languages and currencies are ignored" do
    assert_nil save(locales: %w[en xx], currencies: %w[EUR XXX])

    settings = ShopSettings.load
    assert_equal %w[en], settings.locales
    assert_equal %w[EUR], settings.currencies
  end

  test "outdated stored values fall back to safe defaults" do
    Setting.create!(key: "locales", value: "de,fr")
    Setting.create!(key: "default_locale", value: "de")
    Setting.create!(key: "currencies", value: "")
    Setting.create!(key: "default_currency", value: "USD")

    settings = ShopSettings.load
    assert_equal %w[en sk], settings.locales
    assert_equal "en", settings.default_locale
    assert_equal %w[EUR CZK], settings.currencies
    assert_equal "EUR", settings.default_currency
  end

  test "saving again updates the existing rows" do
    save
    save(default_locale: "sk")

    assert_equal 4, Setting.count
    assert_equal "sk", ShopSettings.load.default_locale
  end
end
