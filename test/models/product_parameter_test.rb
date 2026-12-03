require "test_helper"

class ProductParameterTest < ActiveSupport::TestCase
  test "product lists its parameters in the order defined by the category" do
    list = products(:guitar).parameter_list

    assert_equal [ [ "Number of frets", "22" ], [ "Pickup configuration", "HSS" ] ],
                 list.map { |parameter, value| [ parameter.name, value ] }
  end

  test "parameters without a value are left out" do
    assert_empty products(:amp).parameter_list
  end

  test "parameter name is translated" do
    I18n.with_locale(:sk) do
      assert_equal "Počet pražcov", category_parameters(:frets).name
      assert_equal "Pickup configuration", category_parameters(:pickups).name
    end
  end

  test "a product cannot have a parameter of another category" do
    parameter = ProductParameter.new(product: products(:guitar), category_parameter: category_parameters(:pieces), value: "1")

    assert_not parameter.valid?
    assert parameter.errors[:category_parameter].any?
  end

  test "a product has at most one value per parameter" do
    duplicate = ProductParameter.new(product: products(:guitar), category_parameter: category_parameters(:frets), value: "24")

    assert_not duplicate.valid?
  end

  test "deleting a category parameter removes its values" do
    assert_difference -> { ProductParameter.count }, -1 do
      category_parameters(:frets).destroy!
    end
  end
end
