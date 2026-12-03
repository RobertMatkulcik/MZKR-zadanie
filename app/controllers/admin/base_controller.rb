module Admin
  # Everything in the back office requires a signed-in administrator.
  class BaseController < ApplicationController
    before_action :require_admin
    # Back office pages contain customer data; never keep them in caches.
    before_action :no_store

    private
      def require_admin
        if !signed_in?
          redirect_to new_session_path, alert: "Please log in to continue."
        elsif !current_user.admin?
          # Do not reveal to customers that the back office exists.
          raise ActionController::RoutingError, "Not Found"
        end
      end
  end
end
