module Admin
  # Everything in the back office requires a logged-in administrator.
  class BaseController < ApplicationController
    before_action :require_admin
    # Back office pages contain customer data; never keep them in caches.
    before_action :no_store
  end
end
