# frozen_string_literal: true

Rails.application.routes.draw do
  devise_for :admin_users, ActiveAdmin::Devise.config
  ActiveAdmin.routes(self)
  namespace :api do
    resources :couples, only: %i[index show create update] do
      resources :relatives, only: :create, module: :couples
    end
    # People, their couples and parents (docs/epics/multiple-spouses.md).
    resources :people, only: %i[index show create update destroy] do
      member do
        post :restore
        get :tree
        get :descendants
        delete :hard_delete
      end
      resources :couples, only: %i[create update], module: :people
      resources :name_tokens, only: %i[index create], module: :people
      resources :relative_suggestions, only: %i[index update], module: :people
      resources :activities, only: :index, module: :people
      resources :grandchildren, only: %i[show destroy], module: :people do
        post :assign_parent, on: :member
      end
      resources :photos, only: %i[index create update destroy]
      resources :albums, only: %i[index create update destroy] do
        resources :photos, only: %i[create update destroy]
      end
      resources :media_items, only: %i[index create update destroy]
      resource :instagram_avatar, only: :create, module: :people
      resource :facebook_avatar, only: :create, module: :people
      resource :odnoklassniki_avatar, only: :create, module: :people
      resource :avatar, only: :destroy, module: :people
      resource :profile, only: :show, module: :people
      resources :duplicates, only: :destroy, module: :people
      resources :tagged_photos, only: :index, module: :people
      resource :face, only: :update, module: :people
    end
    resource :session, only: %i[show create destroy]
    resource :snapshot, only: :show
    resources :photos, only: %i[index create update destroy] do
      resources :comments, only: %i[create destroy], controller: :photo_comments
      resources :tags, only: %i[create update destroy], controller: :photo_tags do
        resources :matches, only: %i[index create], controller: :photo_tag_matches
        resources :rejections, only: :create, controller: :photo_tag_rejections
      end
      resources :faces, only: %i[index create], controller: :photo_faces
      resources :likes, only: %i[index create destroy], controller: :photo_likes
      resource :back, only: %i[create destroy], controller: :photo_backs
    end
    resources :albums, only: %i[index create update destroy] do
      resources :photos, only: %i[create update destroy]
    end
    resources :documents, only: %i[index show create update destroy] do
      resource :file, only: :show, module: :documents
    end
    resources :document_groups, only: %i[index create update destroy] do
      resources :documents, only: :create
    end
    resource :document_search, only: :show
    resources :unread_photos, only: :index
    resources :activities, only: :index
    resources :authors, only: :index do
      resource :person, only: %i[new create update], module: :authors
    end
    resources :pending_people, only: %i[index update destroy] do
      get :matches, on: :member
      post :approve, on: :member
      post :assign, on: :member
    end
    post 'chrome_extension/session', to: 'chrome_extension#session'
    post 'chrome_extension/lookup', to: 'chrome_extension#lookup'
    post 'chrome_extension/people', to: 'chrome_extension#create_person'
    get 'chrome_extension/people', to: 'chrome_extension_relatives#people'
    get 'chrome_extension/couples', to: 'chrome_extension_relatives#couples'
    get 'chrome_extension/name_guess', to: 'chrome_extension_relatives#name_guess'
    post 'chrome_extension/people/:uuid/relatives', to: 'chrome_extension_relatives#create'
    get 'chrome_extension/faces', to: 'chrome_extension#faces'
    patch 'chrome_extension/people/:uuid/instagram', to: 'chrome_extension#assign_person'
    put 'chrome_extension/people/:uuid/face', to: 'chrome_extension#update_face'
    put 'chrome_extension/people/:uuid/avatar', to: 'chrome_extension#update_avatar'
    patch 'chrome_extension/people/:uuid', to: 'chrome_extension#update_person'
    delete 'chrome_extension/people/:uuid', to: 'chrome_extension#destroy_person'
    post 'facebook_extension/lookup', to: 'facebook_extension#lookup'
    post 'facebook_extension/people', to: 'facebook_extension#create'
    patch 'facebook_extension/people/:uuid', to: 'facebook_extension#update'
    post 'facebook_extension/people/:uuid/spouse', to: 'facebook_extension#create_spouse'
    post 'facebook_extension/people/:uuid/albums', to: 'facebook_extension#create_album'
    get 'facebook_extension/people/:uuid/photos', to: 'facebook_extension#photos'
    ['', '/albums/:album_id'].each do |owner|
      post "facebook_extension/people/:uuid#{owner}/photos", to: 'facebook_extension#create_photo'
      patch "facebook_extension/people/:uuid#{owner}/photos/:photo_id", to: 'facebook_extension#update_photo'
      post "facebook_extension/people/:uuid#{owner}/photos/:photo_id/comments",
           to: 'facebook_extension#create_photo_comments'
      post "facebook_extension/people/:uuid#{owner}/photos/:photo_id/likes",
           to: 'facebook_extension#create_photo_likes'
    end
    resource :instagram_profile, only: :show
    resource :facebook_profile, only: :show
    resource :odnoklassniki_profile, only: :show
    resource :instagram_photo, only: :show
    post 'instagram_network/scan', to: 'instagram_network#scan'
    get 'instagram_network/photo', to: 'instagram_network#photo'
    post 'instagram_network/import', to: 'instagram_network#import'
    resources :instagram_candidate_projects, only: %i[index show] do
      resources :people, only: %i[update destroy], controller: 'instagram_candidate_people' do
        post :add_to_tree, on: :member
      end
    end
    resources :faces, only: :index
    resources :admin_users, only: :index
    post 'gedcom/import', to: 'gedcom#import'
    get 'gedcom/export/:id', to: 'gedcom#export'
  end
end
