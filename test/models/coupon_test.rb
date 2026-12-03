require "test_helper"

class CouponTest < ActiveSupport::TestCase
  Line = Struct.new(:product, :total_cents)

  setup do
    @regular = Line.new(products(:guitar), 27_900)
    @on_sale = Line.new(products(:tuner), 7_900)
    @eur = Currency.base
  end

  test "is usable only when active and within its validity dates" do
    assert coupons(:welcome).usable?
    assert_not coupons(:expired).usable?
    assert_not coupons(:future).usable?
    assert_not coupons(:inactive).usable?
  end

  test "validity dates are inclusive" do
    coupon = Coupon.new(code: "RANGE", percent_off: 5, valid_from: Date.new(2026, 12, 1), valid_until: Date.new(2026, 12, 24))

    assert_not coupon.usable?(Date.new(2026, 11, 30))
    assert coupon.usable?(Date.new(2026, 12, 1))
    assert coupon.usable?(Date.new(2026, 12, 24))
    assert_not coupon.usable?(Date.new(2026, 12, 25))
  end

  test "is found by code regardless of case and surrounding spaces" do
    assert_equal coupons(:welcome), Coupon.usable_by_code("  welcome10 ")
    assert_nil Coupon.usable_by_code("OLD15")
    assert_nil Coupon.usable_by_code("OFF50")
    assert_nil Coupon.usable_by_code("NOPE")
    assert_nil Coupon.usable_by_code(nil)
  end

  test "percentage coupon skips products on sale by default" do
    assert_equal 2_790, coupons(:welcome).discount_for([ @regular, @on_sale ], @eur)
    assert_equal 0, coupons(:welcome).discount_for([ @on_sale ], @eur)
  end

  test "percentage coupon can include products on sale" do
    coupons(:welcome).update!(applies_to_sale_items: true)

    assert_equal 3_580, coupons(:welcome).discount_for([ @regular, @on_sale ], @eur)
  end

  test "fixed coupon takes its amount off" do
    assert_equal 2_000, coupons(:fixed).discount_for([ @regular, @on_sale ], @eur)
  end

  test "fixed coupon never exceeds the eligible amount" do
    cheap = Line.new(products(:strings), 650)

    assert_equal 650, coupons(:fixed).discount_for([ cheap ], @eur)

    coupons(:fixed).update!(applies_to_sale_items: false)
    assert_equal 0, coupons(:fixed).discount_for([ @on_sale ], @eur)
  end

  test "fixed coupon is converted to the currency of the cart" do
    czk = Currency.find("CZK")
    line = Line.new(products(:guitar), czk.convert(27_900))

    assert_equal 50_400, coupons(:fixed).discount_for([ line ], czk)
  end

  test "percentage is rounded to whole cents" do
    coupon = Coupon.new(kind: :percent, percent_off: 15)

    assert_equal 98, coupon.discount_for([ Line.new(products(:strings), 650) ], @eur)
  end

  test "normalizes the code and requires it to be unique" do
    coupon = Coupon.new(code: " welcome10 ", percent_off: 5)

    assert_not coupon.valid?
    assert_equal "WELCOME10", coupon.code
    assert_includes coupon.errors[:code], "has already been taken"
  end

  test "validates the code format" do
    [ "AB", "has space", "ÚČET10", "a" * 31 ].each do |code|
      assert_not Coupon.new(code: code, percent_off: 5).valid?, code
    end

    assert Coupon.new(code: "black-friday_26", percent_off: 5).valid?
  end

  test "percentage coupon needs a percentage between 1 and 100" do
    [ nil, 0, 101, -5 ].each do |percent|
      assert_not Coupon.new(code: "PCT", kind: :percent, percent_off: percent).valid?, percent.inspect
    end
  end

  test "fixed coupon needs a positive amount" do
    assert_not Coupon.new(code: "FIX", kind: :fixed).valid?
    assert_not Coupon.new(code: "FIX", kind: :fixed, amount_off: "0").valid?
    assert_not Coupon.new(code: "FIX", kind: :fixed, amount_off: "abc").valid?
    assert Coupon.new(code: "FIX", kind: :fixed, amount_off: "12,50").valid?
  end

  test "keeps only the value that belongs to its type" do
    coupon = Coupon.create!(code: "SWITCH", kind: :fixed, percent_off: 10, amount_off: "5")

    assert_nil coupon.percent_off
    assert_equal 500, coupon.amount_off_cents
  end

  test "valid until cannot be before valid from" do
    coupon = Coupon.new(code: "DATES", percent_off: 5, valid_from: Date.new(2026, 12, 10), valid_until: Date.new(2026, 12, 1))

    assert_not coupon.valid?
    assert coupon.errors[:valid_until].any?
  end

  test "describes the discount" do
    assert_equal "10 %", coupons(:welcome).description
    assert_equal "20,00 €", coupons(:fixed).description
  end
end
