module Admin
  class CategoriesController < BaseController
    # Number of empty rows offered for adding new parameters.
    BLANK_PARAMETER_ROWS = 3

    before_action :set_category, only: %i[edit update destroy]

    def index
      @categories = Category.alphabetical.includes(:parameters)
      @product_counts = Product.group(:category_id).count
    end

    def new
      @category = Category.new
      build_blank_parameters
    end

    def create
      @category = Category.new(category_params)

      if @category.save
        redirect_to admin_categories_path, notice: "Category was created."
      else
        build_blank_parameters
        render :new, status: :unprocessable_content
      end
    end

    def edit
      build_blank_parameters
    end

    def update
      if @category.update(category_params)
        redirect_to admin_categories_path, notice: "Category was updated."
      else
        build_blank_parameters
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      if @category.destroy
        redirect_to admin_categories_path, notice: "Category was deleted."
      else
        redirect_to admin_categories_path, alert: "A category that has products cannot be deleted."
      end
    end

    private
      def set_category
        @category = Category.find_by!(slug: params[:slug])
      end

      def category_params
        params.expect(category: [ :name_en, :name_sk, :slug,
                                  parameters_attributes: [ %i[id name_en name_sk position _destroy] ] ])
      end

      def build_blank_parameters
        BLANK_PARAMETER_ROWS.times { @category.parameters.build }
      end
  end
end
