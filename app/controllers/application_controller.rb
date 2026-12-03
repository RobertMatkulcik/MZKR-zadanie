class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  helper_method :current_cart, :admin_signed_in?

  # The administrator is logged out after this period of inactivity. The
  # session lives in a cookie that cannot be revoked on the server, so the
  # timeout also limits how long a leaked cookie stays usable.
  ADMIN_SESSION_TIMEOUT = 30.minutes

  private
    def admin_signed_in?
      seen_at = session[:admin_seen_at]

      seen_at.is_a?(Integer) && Time.zone.at(seen_at) > ADMIN_SESSION_TIMEOUT.ago
    end

    def current_cart
      @current_cart ||= Cart.new(session[:cart] ||= {})
    end
end
