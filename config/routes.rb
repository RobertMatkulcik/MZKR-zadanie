Rails.application.routes.draw do
  # Health check used by the container healthcheck and uptime monitors.
  get "up" => "rails/health#show", as: :rails_health_check

  root "products#index"

  resources :products, only: %i[index show]

  resource :cart, only: :show
  resources :cart_items, only: %i[create update destroy], param: :product_id

  resources :orders, only: %i[new create show], param: :token
end
