require "test_helper"

class CatalogueTest < ActionDispatch::IntegrationTest
  test "lists all products with prices" do
    get root_path

    assert_response :success
    assert_select "td", text: "Ceramic Mug"
    assert_select "td", text: "12,90 €"
    assert_select "td", text: /Sold out/
  end

  test "shows a product detail" do
    get product_path(products(:mug))

    assert_response :success
    assert_select "h1", "Ceramic Mug"
  end

  test "responds with 404 for an unknown product" do
    get product_path(id: 0)

    assert_response :not_found
  end
end
