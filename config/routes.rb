Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      get :feed, to: 'feeds#index'
    end
  end
end
