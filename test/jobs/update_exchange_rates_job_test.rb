require "test_helper"

class UpdateExchangeRatesJobTest < ActiveJob::TestCase
  # Temporarily replaces a class method.
  def with_class_method(klass, name, implementation)
    klass.define_singleton_method(name, &implementation)
    yield
  ensure
    klass.singleton_class.send(:remove_method, name)
  end

  test "never raises, even when the update itself blows up" do
    with_class_method(ExchangeRateUpdate, :new, ->(*) { raise "boom" }) do
      assert_nothing_raised { UpdateExchangeRatesJob.perform_now }
    end

    assert_equal BigDecimal("25.2"), Currency.find("CZK").rate
  end

  test "the shop keeps working when the rates table cannot be read" do
    with_class_method(ExchangeRate, :pluck, ->(*) { raise ActiveRecord::StatementInvalid, "relation does not exist" }) do
      assert_equal BigDecimal("25.2"), Currency.find("CZK").rate
    end
  end
end
