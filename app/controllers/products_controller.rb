class ProductsController < ApplicationController
  def index
    @products = Product.includes(:category).alphabetical
  end

  def show
    @product = Product.find(params[:id])
  end
end
