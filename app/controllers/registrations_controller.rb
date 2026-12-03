class RegistrationsController < ApplicationController
  rate_limit to: 10, within: 10.minutes, only: :create,
             with: -> { redirect_to new_registration_path, alert: "Too many attempts. Try again later." }

  def new
    return redirect_to root_path if signed_in?

    @user = User.new
  end

  def create
    # The role is not among the permitted parameters: registration always
    # creates a customer.
    @user = User.new(user_params)

    if @user.save
      log_in(@user)
      redirect_to root_path, notice: "Welcome, #{@user.name}! Your account was created."
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def user_params
      params.expect(user: %i[name email password password_confirmation])
    end
end
