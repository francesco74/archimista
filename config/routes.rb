Rails.application.routes.draw do

  # Controlli di salute (Kubernetes, Docker)
  get 'up',       :to => 'health#show'
  get 'up/ready', :to => 'health#ready'

  devise_for :users, :path_names => { :sign_in => 'login', :sign_out => 'logout' }

  resources :users do
    put 'toggle_active', on: :member
  end

  # Polymorphic resources (must be here, prior to parent resources)
  resources :digital_objects, :only => [:destroy] do
    collection do
      get :all
      get :disabled
      # modificano dati: POST, così li copre la protezione CSRF
      post :sort
      post :bulk_destroy
    end
  end
  resources :group_images, :only => [:destroy] do
    collection do
      get :all
      get :disabled
      # modificano dati: POST, così li copre la protezione CSRF
      post :sort
      post :bulk_destroy
    end
  end

  # Logo e testi dell'intestazione di ArchiVista (solo superadmin)
  resource :site_setting, :only => [:edit, :update]

  resources :groups do
    resources :group_carousel_images, :except => [:show, :destroy], :controller => "group_images", :type => "carousel"
    resources :group_logo_images, :except => [:show, :destroy], :controller => "group_images", :type => "logo"
  end

  get "search" => "search#index", :as => :search

  resources :fonds, :except => [:new] do
    member do
      get    :tree
      get    :treeview
      put    :ajax_update
      patch  :ajax_update
      put    :rename
      put    :move
      get    :merge_with
      post   :merge
      get    :split_fond
      post   :split
      get    :trash
      get    :trashed_subtree
      put    :move_to_trash
      put    :restore_subtree
      delete :destroy_subtree
      put    :publish
      put    :unpublish
    end
    collection do
      get  :save_a_tree
      post :saving_the_tree
      get  :list
      post :ajax_create
    end

    resources :units do
      collection do
        get  :gridview
        post :gridview
        get  :grid
        post :add_rows
        put  :remove_rows
        put  :set_completeness
        put  :reorder_rows
        put  :reorder_preview
        put  :undo_reorder
      end
    end
    get  'digital_objects/titles', :to => 'digital_object_titles#show', :as => :digital_objects_titles
    post 'digital_objects/titles', :to => 'digital_object_titles#create'
    resources :digital_objects, :except => [:show, :destroy]
  end

  resources :units, :except => [:new] do
    member do
      put   :ajax_update
      patch :ajax_update
      get   :render_full_path
      get   :preferred_event
      get   :textfield_form
      put   :update_event
      get   :move
      post  :move_down
      post  :move_up
    end
    collection do
      get :list_oa_mtc
      get :list_oa_ogtd
      get :list_bdm_ogtd
      get :list_bdm_mtcm
      get :list_bdm_mtct
      get :sc2_voc_list
      put :classify
    end

    # OPTIMIZE: rinominare in subunits ?
    resources :children, :controller => 'units', :only => 'new' do
      collection do
      end
    end
    get  'digital_objects/titles', :to => 'digital_object_titles#show', :as => :digital_objects_titles
    post 'digital_objects/titles', :to => 'digital_object_titles#create'
    resources :digital_objects, :except => [:show, :destroy]
  end

  resources :creators do
    collection do 
      get :list
    end
    get  'digital_objects/titles', :to => 'digital_object_titles#show', :as => :digital_objects_titles
    post 'digital_objects/titles', :to => 'digital_object_titles#create'
    resources :digital_objects, :except => [:show, :destroy]
  end

  resources :custodians do
    collection do
      get :list
    end
    get  'digital_objects/titles', :to => 'digital_object_titles#show', :as => :digital_objects_titles
    post 'digital_objects/titles', :to => 'digital_object_titles#create'
    resources :digital_objects, :except => [:show, :destroy]
  end

  resources :sources do
    collection do
      get :list
    end
    get  'digital_objects/titles', :to => 'digital_object_titles#show', :as => :digital_objects_titles
    post 'digital_objects/titles', :to => 'digital_object_titles#create'
    resources :digital_objects, :except => [:show, :destroy]
  end

  resources :institutions do
    collection do
      get :list
    end
  end

  resources :document_forms do
    collection do
      get :list
    end
  end

  resources :projects do
    collection do
      get :list
      put :publish
      put :unpublish
    end
  end

  resources :editors do
    collection do
      get  :list
      get  :modal_new
      post :modal_create
    end
  end

  # Strumenti
  resources :headings do
    collection do
      get  :import_csv
      post :preview_csv
      post :save_csv
      get  :list
      get  :modal_new
      post :modal_create
      get  :modal_link
      get  :ajax_list
      post :ajax_remove
      post :ajax_link
    end
  end

  resources :anagraphics do
    collection do
      get  :import_csv
      post :preview_csv
      post :save_csv
      get  :list
      get  :modal_new
      post :modal_create
      get  :modal_link
      get  :ajax_list
      post :ajax_remove
      post :ajax_link
    end
  end

  resources :reports, :only => [:index] do
    member do
      get  :dashboard
      get  :summary
      get  :inventory
      post :inventory
      get  :creators
      get  :custodians
      get  :labels
      get  :units
      get  :custodian
      post :custodian
      get  :project
      post :project
    end
    collection do
      get :download
    end
  end

  resources :record_changes, :only => [:index]

  resources :quality_checks, :only => [:index] do
    member do
      get :fond
      get :units
      get :creator
      get :custodian
    end
  end

resources :multiple_occours, :only => [:index] do
    member do
      post :merge
    end
  end

  resources :imports, :only => [:index, :new, :create, :destroy]
  resources :exports, :only => [:index] do
    collection do
      get :download
      get :xml
      get :fonds_aef
      get :units_ead
      post :units
    end
  end
  resources :exports_batch, :only => [:index] do
    collection do
      post :icarimport
      post :aefallfonds
      post :aeffondsnoancestry
      post :aefallfondsnoancestry
      post :aefprojects
      post :aefallprojects
      post :aefcustodiansproject
      post :aefcustodians
      post :aefallcustodians
      post :xmlallfonds
      post :xmlfondsnoancestry
      post :xmlallfondsnoancestry
      post :xmlsourcesproject
      post :xmlsources
      post :xmlallsources
    end
  end    

  # Vocabolari
  resources :vocabularies, :only => [:index]

  resources :creator_corporate_types, :only => [:index]
  resources :custodian_types, :only => [:index]
  resources :source_types, :only => [:index]

  resources :activities, :only => [:index] do
    collection do
      get :list
    end
  end
  resources :places, :only => [:index] do
    collection do
      get :cities
      get :countries
    end
  end
  resources :langs, :only => [:index]

  # Non-Resourceful Routes
  root :to => 'site#dashboard'
  resources :about, :only => [:index], :to => "site#about"
  match :parse_textile, :only => [:index], :to => "site#parse_textile", :via => [:get, :post]

end

