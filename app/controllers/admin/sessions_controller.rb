module Admin
  # Administrator login and logout, separate from the customer login.
  class SessionsController < BaseController
    skip_before_action :require_admin, only: %i[new create]
    rate_limit to: 10, within: 3.minutes, only: :create,
               with: -> { redirect_to new_admin_session_path, alert: "Too many attempts. Try again later." }

    def new
      redirect_to admin_root_path if current_admin
    end

    def create
      admin = AdminUser.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

      if admin
        log_in(:admin, admin)
        redirect_to admin_root_path, notice: "You are logged in."
      else
        flash.now[:alert] = "Invalid e-mail or password."
        render :new, status: :unprocessable_content
      end
    end

    def destroy
      log_out(:admin)

      redirect_to new_admin_session_path, notice: "You have been logged out."
    end
  end
end
