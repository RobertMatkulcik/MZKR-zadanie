module Admin
  class ProductsController < BaseController
    before_action :set_product, only: %i[edit update destroy]

    def index
      @products = Product.includes(:category).alphabetical
    end

    def new
      @product = Product.new(stock: 0)
    end

    def create
      @product = Product.new(product_params)

      if @product.save
        # Parameters depend on the chosen category, so they are filled in
        # on the edit page once the product exists.
        redirect_to edit_admin_product_path(@product), notice: "Product was created. You can fill in its parameters now."
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @product.update(product_params)
        redirect_to admin_products_path, notice: "Product was updated."
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      if @product.destroy
        redirect_to admin_products_path, notice: "Product was deleted."
      else
        redirect_to admin_products_path, alert: "A product that has been ordered cannot be deleted."
      end
    end

    private
      def set_product
        @product = Product.find(params[:id])
      end

      def product_params
        params.expect(product: [ :category_id, :brand, :name, :description_en, :description_sk, :price, :sale_price, :stock,
                                 parameter_values: {} ])
      end
  end
end
