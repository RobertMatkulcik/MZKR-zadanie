# Session-based authentication shared by all controllers.
#
# The session (an encrypted cookie) holds the user id and the time of the last
# request. A cookie cannot be revoked on the server, so every request checks
# that the user still exists and that the session has not been idle for longer
# than the user's timeout.
module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :current_user, :signed_in?
  end

  private
    def current_user
      return @current_user if defined?(@current_user)

      @current_user = resume_session
    end

    def signed_in?
      current_user.present?
    end

    def require_login
      redirect_to new_session_path, alert: "Please log in to continue." unless signed_in?
    end

    def log_in(user)
      # A fresh session id after login prevents session fixation; the cart is
      # carried over so the visitor does not lose it.
      cart = session[:cart]
      reset_session
      session[:cart] = cart if cart
      session[:user_id] = user.id
      session[:seen_at] = Time.current.to_i
      @current_user = user
    end

    def log_out
      session.delete(:user_id)
      session.delete(:seen_at)
      @current_user = nil
    end

    def resume_session
      user = User.find_by(id: session[:user_id]) if session[:user_id]
      seen_at = session[:seen_at]

      if user && seen_at.is_a?(Integer) && Time.zone.at(seen_at) > user.session_timeout.ago
        # Sliding expiration: every request extends the session.
        session[:seen_at] = Time.current.to_i
        user
      else
        log_out
      end
    end
end
