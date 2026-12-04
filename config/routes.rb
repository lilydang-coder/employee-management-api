Rails.application.routes.draw do
  devise_for :users, path: "api", path_names: {sign_in: "login", sign_out: "logout"}, controllers: {unlocks: "api/unlocks"}

  namespace :api do
    resources :users, only: [:create, :index, :show, :update]
    resources :departments, only: [:create, :index, :update, :destroy, :show]
    resources :projects, only: [:index, :create, :show, :destroy, :update] do
          resources :project_users, only: [:index, :create, :show, :destroy]
    end
    

    get "me", to:"users#me"
    patch "me", to: "users#update_profile"
    get "/me/projects", to: "project_users#my_projects"
  end
end
