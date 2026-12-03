require "test_helper"

module Admin
  class CategoriesTest < ActionDispatch::IntegrationTest
    test "requires a logged-in administrator" do
      get admin_categories_path
      assert_redirected_to new_admin_session_path

      post admin_categories_path, params: { category: { name_en: "Hacked" } }
      assert_redirected_to new_admin_session_path
      assert_not Category.exists?(name_en: "Hacked")

      log_in_as customers(:jana)
      delete admin_category_path(categories(:empty))
      assert_redirected_to new_admin_session_path
      assert Category.exists?(categories(:empty).id)
    end

    test "lists categories" do
      log_in_as_admin

      get admin_categories_path

      assert_response :success
      assert_select "td", text: "Electric Guitars"
      assert_select "td", text: "Number of frets and Pickup configuration"
    end

    test "creates a category with parameters" do
      log_in_as_admin
      get new_admin_category_path
      assert_response :success

      assert_difference -> { Category.count } => 1, -> { CategoryParameter.count } => 2 do
        post admin_categories_path, params: { category: {
          name_en: "Ukuleles", name_sk: "Ukulele", slug: "",
          parameters_attributes: {
            "0" => { name_en: "Size", name_sk: "Veľkosť", position: 0 },
            "1" => { name_en: "Number of strings", name_sk: "", position: 1 },
            "2" => { name_en: "", name_sk: "", position: "" }
          }
        } }
      end

      assert_redirected_to admin_categories_path
      category = Category.find_by!(slug: "ukuleles")
      assert_equal "Ukulele", category.name_sk
      assert_equal [ "Size", "Number of strings" ], category.parameters.map(&:name_en)
    end

    test "shows validation errors" do
      log_in_as_admin

      assert_no_difference -> { Category.count } do
        post admin_categories_path, params: { category: { name_en: "", slug: "Not A Slug" } }
      end

      assert_response :unprocessable_content
      assert_select "#error_explanation li", text: "Name en can't be blank"
      assert_select "#error_explanation li", text: "Slug is invalid"
    end

    test "updates a category, renames and removes parameters" do
      log_in_as_admin
      get edit_admin_category_path(categories(:guitars))
      assert_response :success

      assert_difference -> { CategoryParameter.count } => -1, -> { ProductParameter.count } => -1 do
        patch admin_category_path(categories(:guitars)), params: { category: {
          name_en: "Electric Guitars", name_sk: "Elektrické gitary (nové)",
          parameters_attributes: {
            "0" => { id: category_parameters(:frets).id, name_en: "Frets", name_sk: "Pražce", position: 0 },
            "1" => { id: category_parameters(:pickups).id, _destroy: "1" }
          }
        } }
      end

      assert_redirected_to admin_categories_path
      assert_equal "Elektrické gitary (nové)", categories(:guitars).reload.name_sk
      assert_equal "Frets", category_parameters(:frets).reload.name_en
      assert_equal "electric-guitars", categories(:guitars).slug
    end

    test "a parameter of another category cannot be changed through the form" do
      log_in_as_admin

      patch admin_category_path(categories(:guitars)), params: { category: {
        name_en: "Electric Guitars",
        parameters_attributes: { "0" => { id: category_parameters(:pieces).id, name_en: "Hijacked" } }
      } }

      assert_response :not_found
      assert_equal "Pieces in pack", category_parameters(:pieces).reload.name_en
    end

    test "deletes an empty category but not one with products" do
      log_in_as_admin

      assert_difference -> { Category.count }, -1 do
        delete admin_category_path(categories(:empty))
      end
      assert_redirected_to admin_categories_path

      assert_no_difference -> { Category.count } do
        delete admin_category_path(categories(:guitars))
      end
      follow_redirect!
      assert_select ".flash-alert", text: "A category that has products cannot be deleted."
    end
  end
end
