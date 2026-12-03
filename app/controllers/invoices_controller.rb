# Printable invoice or credit note of an order. Like the order itself, it is
# reachable only through the order's random token.
class InvoicesController < ApplicationController
  def show
    no_store
    response.headers["X-Robots-Tag"] = "noindex, nofollow"

    @order = Order.includes(:order_items).find_by!(token: params[:order_token])
    @invoice = @order.invoices.find_by!(number: params[:number])
  end
end
