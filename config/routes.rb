require "sidekiq/web"
require "sidekiq/cron/web"

Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  devise_for :users
  authenticate :user, ->(user) { user.admin? } do
    mount Sidekiq::Web => "/sidekiq"
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"

  get "deals" => "deals#index"
  get "dashboard" => "dashboard#index"

  namespace :admin do
    get "dashboard" => "dashboard#index"
    get "users" => "users#index"
    get "admins" => "users#admins"
    get "customers" => "users#customers"
    get "users/:id/transactions" => "users#transactions", as: :user_transactions
    get "transactions" => "transactions#index"
  end

  namespace :api do
    namespace :v1 do
      resources :transactions, only: :create
    end
  end
end
