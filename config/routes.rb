Rails.application.routes.draw do

  resources :floor_maps do
    resources :floor_tables, only: %i[create update destroy]
  end
  # Admin management for QR redirects
  resources :qr_redirects, except: [:show]

  resources :vendors do
    collection do
      get :directory
    end
    member do
      get :edit_pin
      patch :update_pin
      patch :update_override_rate
    end
  end
  resource :vendor_session, only: [:new, :create, :destroy]
  resources :sponsors
  resources :events do
    resources :vendor_signups, only: [:new, :create]
    resources :check_ins, only: [:index, :new, :create, :destroy]
    resource :table_selection, only: [:show, :update], controller: "event_table_selections"
  end
  resources :marketplace_requests, path: "marketplace" do
    member do
      patch :mark_fulfilled
    end
  end
  resources :attendee_rewards, only: [:index, :create, :destroy] do
    member do
      patch :claim
      patch :expire
      patch :unexpire
      patch :toggle_pickup
    end
    collection do
      post :notify_top_15
      post :draw_random
      post :create_custom
    end
  end
  # Attendee login / logout
  resource :attendee_session, only: [:new, :create, :destroy]

  # Attendee profile & self-service PIN change (+ admin index/destroy)
  resources :attendees do
    member do
      get :edit_pin
      patch :update_pin
    end
  end

  # Optional: self-service "Forgot PIN" via email/username
  resource :pin_reset, only: [:new, :create, :edit, :update]
  get "alameda", to: "static#alameda", as: :alameda
  get "carmichael", to: "static#carmichael", as: :carmichael
  get "/checkin", to: "qr_redirects#show", defaults: { slug: "checkin" }, as: :checkin_qr
  get "/qr/:slug", to: "qr_redirects#show", as: :public_qr_redirect
  # Standalone vendor self-service profile (not tied to an event)
  get   "vendor/profile/edit", to: "vendors#edit_profile",   as: :edit_vendor_profile
  patch "vendor/profile",      to: "vendors#update_profile", as: :vendor_profile
  get "sessions/new"
  get "sessions/create"
  get "sessions/destroy"
  get "/sitemap.xml", to: "sitemaps#show", defaults: { format: :xml }
  get "dashboard" => "static#dashboard"
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"
  get "gallery" => "static#gallery"
  get "all_about_sip" => "static#all_about_sip"
  root "static#index"
end