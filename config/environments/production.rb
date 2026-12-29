Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # In the development environment your application's code is reloaded on
  # every request. This slows down response time but is perfect for development
  # since you don't have to restart the web server when you make code changes.
  config.cache_classes = true

  # Do not eager load code on boot.
  # Tutto il codice caricato all'avvio (verificato con rails zeitwerk:check): niente ritardi
  # alla prima richiesta e route già pronte (con Rails 8 e eager_load spento le route si
  # caricavano solo alla prima richiesta).
  config.eager_load = true

  # Show full error reports and disable caching.
  config.consider_all_requests_local       = false
  config.action_controller.perform_caching = true

  config.log_level = :info
  # Log sullo standard output: li raccolgono Docker e Kubernetes (docker compose logs, kubectl logs),
  # che li ruotano; nel container non resta un file che cresce senza limiti e si perde al riavvio.
  # RAILS_LOG_TO_FILE=true: come prima, in log/production.log.
  unless ENV['RAILS_LOG_TO_FILE'] == 'true'
    $stdout.sync = true   # senza, nel container le righe restano in un buffer
    config.logger = ActiveSupport::TaggedLogging.logger($stdout)
  end
  config.log_tags = [:request_id]

  # le richieste di controllo arrivano ogni pochi secondi: non si scrivono nel log
  config.silence_healthcheck_path = %r{\A/up(/ready)?\z}

  # Don't care if the mailer can't send.

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise an error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # rake db:migrate (DB_MIGRATE=true) non riscrive db/schema.rb: nel container il codice
  # non è scrivibile dall'utente dell'applicazione (default di Rails 4.2 in produzione).
  config.active_record.dump_schema_after_migration = false

  # Debug mode disables concatenation and preprocessing of assets.
  # This option may cause significant delays in view rendering with a large
  # number of complex assets.
  config.assets.debug = true

  # Adds additional error checking when serving assets at runtime.
  # Checks for improperly declared sprockets dependencies.
  # Raises helpful error messages.
  config.assets.raise_runtime_errors = true

  # Raises error for missing translations
  # config.action_view.raise_on_missing_translations = true
  # FORCE_SSL=true: redirect da HTTP a HTTPS, cookie con flag "secure" e header HSTS.
  # Dietro l'Ingress (TLS terminato lì) serve l'header X-Forwarded-Proto: https,
  # altrimenti Rails vede HTTP e reindirizza all'infinito. Default spento (test locali in HTTP).
  config.force_ssl = (ENV['FORCE_SSL'] == 'true')
  # i controlli di salute arrivano in HTTP direttamente al container, senza passare dal proxy
  config.ssl_options = { :redirect => { :exclude => ->(request) { request.path.match?(%r{\A/up(/ready)?\z}) } } }
end
