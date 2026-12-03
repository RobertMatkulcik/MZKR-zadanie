class ProductsController < ApplicationController
  def index
    @products = Product.alphabetical
  end

  def show
    @product = Product.find(params[:id])
  end
end
