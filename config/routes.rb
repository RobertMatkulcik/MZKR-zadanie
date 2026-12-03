Rails.application.routes.draw do
  # Health check used by the container healthcheck and uptime monitors.
  get "up" => "rails/health#show", as: :rails_health_check

  root "products#index"

  resources :products, only: %i[index show]
  resources :categories, only: :show, param: :slug

  resource :cart, only: :show
  resource :coupon, only: %i[create destroy]
  resources :cart_items, only: %i[create update destroy], param: :product_id

  resources :orders, only: %i[index new create show], param: :token do
    resources :invoices, only: :show, param: :number
  end

  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]
  resource :preferences, only: :update

  namespace :admin do
    root "dashboard#show"

    resource :session, only: %i[new create destroy]

    resources :categories, except: :show, param: :slug
    resources :products, except: :show
    resources :coupons, except: :show
    resource :settings, only: :update
    resources :exchange_rates, only: %i[index update], param: :currency do
      post :refresh, on: :collection
    end

    resources :orders, only: %i[index show], param: :token do
      member do
        patch :ship
        patch :cancel
      end
    end
  end
end
