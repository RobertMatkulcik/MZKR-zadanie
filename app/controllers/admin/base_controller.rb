module Admin
  # Back office is protected by HTTP Basic authentication. Credentials are
  # taken from the environment; the admin/admin default exists only for
  # local development and tests.
  class BaseController < ApplicationController
    http_basic_authenticate_with(
      name: ENV.fetch("ADMIN_USER", "admin"),
      password: ENV.fetch("ADMIN_PASSWORD") { Rails.env.local? ? "admin" : raise(KeyError, "ADMIN_PASSWORD is not set") }
    )
  end
end
