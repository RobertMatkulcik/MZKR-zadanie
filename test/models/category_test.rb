require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "generates a slug from the name" do
    category = Category.create!(name_en: "Keyboards & Pianos")

    assert_equal "keyboards-pianos", category.slug
    assert_equal "keyboards-pianos", category.to_param
  end

  test "requires a unique slug" do
    category = Category.new(name_en: "Electric Guitars")

    assert_not category.valid?
    assert_includes category.errors[:slug], "has already been taken"
  end

  test "cannot be deleted while it has products" do
    assert_not categories(:guitars).destroy
    assert categories(:empty).destroy
  end

  test "name is translated with a fallback to English" do
    I18n.with_locale(:sk) do
      assert_equal "Elektrické gitary", categories(:guitars).name
      assert_equal "Wind Instruments", categories(:empty).name
    end

    assert_equal "Electric Guitars", categories(:guitars).name
  end
end
