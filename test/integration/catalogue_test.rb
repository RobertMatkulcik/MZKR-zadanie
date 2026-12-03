require "test_helper"

class CatalogueTest < ActionDispatch::IntegrationTest
  test "lists all products with prices" do
    get root_path

    assert_response :success
    assert_select "td", text: "Yamaha Pacifica 112V"
    assert_select "td", text: "279,00 €"
    assert_select "td", text: /Sold out/
  end

  test "shows a product detail" do
    get product_path(products(:guitar))

    assert_response :success
    assert_select "h1", "Yamaha Pacifica 112V"
  end

  test "responds with 404 for an unknown product" do
    get product_path(id: 0)

    assert_response :not_found
  end

  test "lists categories in the navigation" do
    get root_path

    assert_select "nav[aria-label=Categories] a", text: "Electric Guitars"
    assert_select "nav[aria-label=Categories] a", text: "Accessories"
  end

  test "shows only products of the selected category" do
    get category_path(categories(:accessories))

    assert_response :success
    assert_select "h1", "Accessories"
    assert_select "td", text: "Ernie Ball Regular Slinky"
    assert_select "td", text: "Yamaha Pacifica 112V", count: 0
  end

  test "shows a message for a category without products" do
    get category_path(categories(:empty))

    assert_response :success
    assert_select "p", text: "There are no products in this category yet."
  end

  test "responds with 404 for an unknown category" do
    get category_path(slug: "nope")

    assert_response :not_found
  end
end
