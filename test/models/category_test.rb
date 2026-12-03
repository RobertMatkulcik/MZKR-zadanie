require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "generates a slug from the name" do
    category = Category.create!(name: "Keyboards & Pianos")

    assert_equal "keyboards-pianos", category.slug
    assert_equal "keyboards-pianos", category.to_param
  end

  test "requires a unique slug" do
    category = Category.new(name: "Electric Guitars")

    assert_not category.valid?
    assert_includes category.errors[:slug], "has already been taken"
  end

  test "cannot be deleted while it has products" do
    assert_not categories(:guitars).destroy
    assert categories(:empty).destroy
  end
end
