class CartItemsController < ApplicationController
  before_action :set_product

  def create
    requested = [ params.fetch(:quantity, 1).to_i, 1 ].max
    before = current_cart.quantity_of(@product)
    after = current_cart.add(@product, requested)

    if after == before + requested
      redirect_to cart_path, notice: t("flash.cart_added", name: @product.full_name)
    else
      redirect_to cart_path, alert: t("flash.cart_limited", count: @product.stock, name: @product.full_name)
    end
  end

  def update
    requested = params[:quantity].to_i
    quantity = current_cart.set(@product, requested)

    if quantity < requested
      redirect_to cart_path, alert: t("flash.cart_limited", count: @product.stock, name: @product.full_name)
    else
      redirect_to cart_path, notice: t("flash.cart_updated")
    end
  end

  def destroy
    current_cart.remove(@product)

    redirect_to cart_path, notice: t("flash.cart_removed", name: @product.full_name)
  end

  private
    def set_product
      @product = Product.find(params[:product_id])
    end
end
