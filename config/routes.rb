Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :email_uploads, only: %i[index new create show] do
    resource :reprocess, only: :create, controller: "email_uploads/reprocesses"
  end

  resources :customers, only: %i[index show]

  resources :parsing_logs, only: %i[index show] do
    resource :rerun, only: :create, controller: "parsing_logs/reruns"
  end

  require "sidekiq/web"
  if Rails.env.development? || ENV["ENABLE_SIDEKIQ_WEB"] == "true"
    if Rails.env.development?
      mount Sidekiq::Web => "/sidekiq"
    else
      Sidekiq::Web.use Rack::Auth::Basic do |username, password|
        ActiveSupport::SecurityUtils.secure_compare(username, ENV.fetch("SIDEKIQ_WEB_USERNAME", "")) &
          ActiveSupport::SecurityUtils.secure_compare(password, ENV.fetch("SIDEKIQ_WEB_PASSWORD", ""))
      end
      mount Sidekiq::Web => "/sidekiq"
    end
  end

  # Defines the root path route ("/")
  root to: "email_uploads#index"
end
