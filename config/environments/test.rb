# Ambiente dei test automatici (test/, eseguiti con docker/run-tests.sh)
Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = false

  config.public_file_server.enabled = true
  config.public_file_server.headers = { 'Cache-Control' => 'public, max-age=3600' }

  config.consider_all_requests_local       = true
  config.action_controller.perform_caching = false
  config.cache_store = :null_store

  # Gli errori arrivano al test invece di diventare una pagina 500
  config.action_dispatch.show_exceptions = :none

  # Disattivata come nei default di Rails; i test CSRF la riattivano dove serve
  config.action_controller.allow_forgery_protection = false

  config.active_support.deprecation = :log
  config.log_level = :warn
end
