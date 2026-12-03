# Customer registration. Administrator accounts cannot be created here.
class RegistrationsController < ApplicationController
  rate_limit to: 10, within: 10.minutes, only: :create,
             with: -> { redirect_to new_registration_path, alert: "Too many attempts. Try again later." }

  def new
    return redirect_to root_path if current_customer

    @customer = Customer.new
  end

  def create
    @customer = Customer.new(customer_params)

    if @customer.save
      log_in(:customer, @customer)
      redirect_to root_path, notice: "Welcome, #{@customer.name}! Your account was created."
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def customer_params
      params.expect(customer: %i[name email password password_confirmation])
    end
end
