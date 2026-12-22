# Be sure to restart your server when you modify this file.

# SameSite=Lax: il cookie di sessione non parte con le richieste avviate da altri siti
# (senza load_defaults Rails non lo imposta); il nome resta quello di sempre per non chiudere le sessioni
Rails.application.config.session_store :cookie_store, key: '_sample_app_session', same_site: :lax
