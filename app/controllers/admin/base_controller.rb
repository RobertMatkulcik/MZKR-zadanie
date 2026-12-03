module Admin
  # Everything in the back office requires a signed-in administrator.
  class BaseController < ApplicationController
    before_action :require_admin

    private
      def require_admin
        redirect_to new_admin_session_path, alert: "Please log in to continue." unless admin_signed_in?
      end
  end
end
