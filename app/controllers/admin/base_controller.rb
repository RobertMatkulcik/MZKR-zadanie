module Admin
  # Everything in the back office requires a signed-in administrator.
  class BaseController < ApplicationController
    before_action :require_admin
    # Back office pages contain customer data; never keep them in caches.
    before_action :no_store

    private
      def require_admin
        if admin_signed_in?
          # Sliding expiration: every request extends the session.
          session[:admin_seen_at] = Time.current.to_i
        else
          session.delete(:admin_seen_at)
          redirect_to new_admin_session_path, alert: "Please log in to continue."
        end
      end
  end
end
