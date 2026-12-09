Rails.application.routes.draw do

    devise_for :users, controllers: { registrations: "users/registrations" }
    resources :users, only: :show do
      member do
        patch :avatar
        get :lives
        patch :app_installed
        patch :theme
      end
      resources :media, only: :destroy, module: :users
      resource :follow, only: [:create, :destroy]
      resources :connections, only: :index, module: :users
    end
  root to: "pages#home"
  resources :concert_halls, only: :show
  resources :artists, only: :show
  resources :articles
  resources :events, only: :show do
    resources :medias, except: [:index] do
      resources :reviews, only: [:create, :edit, :update, :destroy] do
        resource :like, only: [:create, :destroy], controller: "review_likes" # liker un commentaire
        resources :replies, only: :create # répondre à un commentaire
      end
      resource :like, only: [:create, :destroy]
    end
    resources :messages, only: [:index, :create] do
      post :typing, on: :collection
    end
    resources :drafts, only: :create # Brouillons : photo prise pendant le concert
  end

  resources :calendars, only: [:create, :destroy]

  # Messagerie privée : boîte de réception, conversation, demandes de message (accepter / refuser)
  resources :conversations, only: [:index, :show, :new, :create, :update, :destroy] do
    member do
      get :media # médias partagés dans la conversation
      get :details # page Détails : membres, renommer, ajouter, quitter, supprimer
      post :add_members
      patch :toggle_admin # nommer / retirer un admin (user_id)
      post :typing # indicateur « en train d’écrire »
      delete :leave
      patch :accept
      delete :decline
    end
    resources :direct_messages, only: :create
  end
  resources :drafts, only: [:index, :create, :edit, :update, :destroy]

  get "search", to: "search#index", as: :search
  get "search/suggestions", to: "search#suggestions", as: :search_suggestions

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
