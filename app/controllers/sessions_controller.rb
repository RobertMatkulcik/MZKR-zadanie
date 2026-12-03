class SessionsController < ApplicationController
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: "Too many attempts. Try again later." }

  def new
    redirect_to after_login_path if signed_in?
  end

  def create
    # authenticate_by takes the same time whether or not the e-mail exists,
    # so the response does not reveal which accounts are registered.
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

    if user
      log_in(user)
      redirect_to after_login_path, notice: "You are logged in."
    else
      flash.now[:alert] = "Invalid e-mail or password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    log_out

    redirect_to root_path, notice: "You have been logged out."
  end

  private
    def after_login_path
      current_user.admin? ? admin_root_path : root_path
    end
end
