Rails.application.routes.draw do
  resources :campaigns, only: [ :index, :new, :create, :show ] do
    member do
      post :start_dispatch
      post :retry_failed
    end
  end

  root "campaigns#index"

  get "up" => "rails/health#show", as: :rails_health_check
end
