# Session-based authentication shared by all controllers.
#
# There are two independent logins: a customer and an administrator. Each has
# its own keys in the session, so one can be logged in or out without
# affecting the other.
#
# The session is an encrypted cookie that cannot be revoked on the server, so
# every request checks that the account still exists and that the login has
# not been idle for longer than the timeout of the given account type.
module Authentication
  extend ActiveSupport::Concern

  SCOPES = { customer: Customer, admin: AdminUser }.freeze

  included do
    helper_method :current_customer, :current_admin
  end

  private
    def current_customer
      return @current_customer if defined?(@current_customer)

      @current_customer = resume_login(:customer)
    end

    def current_admin
      return @current_admin if defined?(@current_admin)

      @current_admin = resume_login(:admin)
    end

    def require_customer
      redirect_to new_session_path, alert: "Please log in to continue." unless current_customer
    end

    def require_admin
      redirect_to new_admin_session_path, alert: "Please log in to continue." unless current_admin
    end

    def log_in(scope, account)
      # A fresh session id after login prevents session fixation. The rest of
      # the session (cart, the other login) is carried over.
      carried_over = session.to_h.except("session_id", "_csrf_token")
      reset_session
      carried_over.each { |key, value| session[key] = value }

      session[:"#{scope}_id"] = account.id
      session[:"#{scope}_seen_at"] = Time.current.to_i
      instance_variable_set(:"@current_#{scope}", account)
    end

    def log_out(scope)
      session.delete(:"#{scope}_id")
      session.delete(:"#{scope}_seen_at")
      instance_variable_set(:"@current_#{scope}", nil)
    end

    def resume_login(scope)
      model = SCOPES.fetch(scope)
      id = session[:"#{scope}_id"]
      seen_at = session[:"#{scope}_seen_at"]
      account = model.find_by(id: id) if id

      if account && seen_at.is_a?(Integer) && Time.zone.at(seen_at) > model::SESSION_TIMEOUT.ago
        # Sliding expiration: every request extends the login.
        session[:"#{scope}_seen_at"] = Time.current.to_i
        account
      else
        log_out(scope)
      end
    end
end
