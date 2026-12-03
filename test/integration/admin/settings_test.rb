require "test_helper"

module Admin
  class SettingsTest < ActionDispatch::IntegrationTest
    setup do
      @params = { locales: %w[en sk], default_locale: "en", currencies: %w[EUR CZK], default_currency: "EUR" }
    end

    test "requires a logged-in administrator" do
      patch admin_settings_path, params: @params.merge(default_locale: "sk")

      assert_redirected_to new_admin_session_path
      assert_equal 0, Setting.count
    end

    test "settings page shows the current values" do
      log_in_as_admin

      get admin_exchange_rates_path

      assert_select "input[name='locales[]'][value=sk][checked]"
      assert_select "input[name='currencies[]'][value=CZK][checked]"
      assert_select "select[name=default_locale] option[selected][value=en]"
    end

    test "changes the default language and currency of the storefront" do
      log_in_as_admin
      patch admin_settings_path, params: @params.merge(default_locale: "sk", default_currency: "CZK")
      assert_redirected_to admin_exchange_rates_path
      delete admin_session_path

      open_session do |visitor|
        visitor.get root_path
        visitor.assert_select "html[lang=sk]"
        visitor.assert_select "h1", "Všetky produkty"
        visitor.assert_select "td", text: "7 030,80 Kč"
      end
    end

    test "a disabled language and currency disappear from the storefront" do
      patch preferences_path, params: { locale: "sk", currency: "CZK" }
      log_in_as_admin
      patch admin_settings_path, params: @params.merge(locales: %w[en], currencies: %w[EUR])

      get root_path
      assert_select "html[lang=en]"
      assert_select "td", text: "279,00 €"
      assert_select ".switcher", count: 0

      patch preferences_path, params: { locale: "sk", currency: "CZK" }
      get root_path
      assert_select "html[lang=en]"
      assert_select "td", text: "279,00 €"
    end

    test "rejects invalid combinations" do
      log_in_as_admin

      patch admin_settings_path, params: @params.merge(locales: [])
      follow_redirect!
      assert_select ".flash-alert", text: "At least one language must be enabled."

      patch admin_settings_path, params: @params.merge(currencies: %w[EUR], default_currency: "CZK")
      follow_redirect!
      assert_select ".flash-alert", text: "The default currency must be one of the enabled currencies."
      assert_equal 0, Setting.count
    end
  end
end
