# The store has a single administrator whose credentials come from the
# environment. The admin/admin default exists only for local development and
# tests; elsewhere a missing ADMIN_PASSWORD is an error.
module AdminCredentials
  def self.valid?(name, password)
    # Both comparisons always run and take constant time, so the response
    # time does not reveal which part was wrong.
    name_matches = ActiveSupport::SecurityUtils.secure_compare(name.to_s, expected_name)
    password_matches = ActiveSupport::SecurityUtils.secure_compare(password.to_s, expected_password)

    name_matches & password_matches
  end

  def self.expected_name
    ENV.fetch("ADMIN_USER", "admin")
  end

  def self.expected_password
    ENV.fetch("ADMIN_PASSWORD") { Rails.env.local? ? "admin" : raise(KeyError, "ADMIN_PASSWORD is not set") }
  end
end
