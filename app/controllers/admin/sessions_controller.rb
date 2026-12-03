module Admin
  class SessionsController < BaseController
    skip_before_action :require_admin, only: %i[new create]
    rate_limit to: 10, within: 3.minutes, only: :create,
               with: -> { redirect_to new_admin_session_path, alert: "Too many attempts. Try again later." }

    def new
      redirect_to admin_root_path if admin_signed_in?
    end

    def create
      if AdminCredentials.valid?(params[:name], params[:password])
        # A fresh session id after login prevents session fixation; the cart
        # is carried over so the visitor does not lose it.
        cart = session[:cart]
        reset_session
        session[:cart] = cart if cart
        session[:admin_seen_at] = Time.current.to_i

        redirect_to admin_root_path, notice: "You are logged in."
      else
        flash.now[:alert] = "Invalid name or password."
        render :new, status: :unprocessable_content
      end
    end

    def destroy
      session.delete(:admin_seen_at)

      redirect_to root_path, notice: "You have been logged out."
    end
  end
end
