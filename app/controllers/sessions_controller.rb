# Customer login and logout.
class SessionsController < ApplicationController
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: "Too many attempts. Try again later." }

  def new
    redirect_to root_path if current_customer
  end

  def create
    # authenticate_by takes the same time whether or not the e-mail exists,
    # so the response does not reveal which accounts are registered.
    customer = Customer.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

    if customer
      log_in(:customer, customer)
      redirect_to root_path, notice: "You are logged in."
    else
      flash.now[:alert] = "Invalid e-mail or password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    log_out(:customer)

    redirect_to root_path, notice: "You have been logged out."
  end
end
