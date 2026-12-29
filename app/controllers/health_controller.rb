# Controlli di salute per Kubernetes e Docker, senza accesso e senza dati nella risposta.
#   /up        l'applicazione risponde
#   /up/ready  risponde anche il database
# Non eredita da ApplicationController: niente sessione, login o permessi.
class HealthController < ActionController::Base
  def show
    render :plain => "ok"
  end

  def ready
    ActiveRecord::Base.connection.select_value("SELECT 1")
    render :plain => "ok"
  rescue ActiveRecord::ActiveRecordError => e
    logger.error "Controllo di salute: database non raggiungibile (#{e.class})"
    render :plain => "database", :status => :service_unavailable
  end
end
