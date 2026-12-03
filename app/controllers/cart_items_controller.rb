class CartItemsController < ApplicationController
  before_action :set_product

  def create
    requested = [ params.fetch(:quantity, 1).to_i, 1 ].max
    before = current_cart.quantity_of(@product)
    after = current_cart.add(@product, requested)

    if after == before + requested
      redirect_to cart_path, notice: "#{@product.full_name} was added to your cart."
    else
      redirect_to cart_path, alert: "Only #{@product.stock} pcs of #{@product.full_name} are available."
    end
  end

  def update
    requested = params[:quantity].to_i
    quantity = current_cart.set(@product, requested)

    if quantity < requested
      redirect_to cart_path, alert: "Only #{@product.stock} pcs of #{@product.full_name} are available."
    else
      redirect_to cart_path, notice: "Your cart was updated."
    end
  end

  def destroy
    current_cart.remove(@product)

    redirect_to cart_path, notice: "#{@product.full_name} was removed from your cart."
  end

  private
    def set_product
      @product = Product.find(params[:product_id])
    end
end
