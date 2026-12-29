# Avvisa chi salva una scheda che un altro ha modificato mentre la teneva aperta (vedi EditConflict).
# Vale per tutti i form con edit_version_field; senza quel campo il salvataggio è come prima.
module EditConflicts
  extend ActiveSupport::Concern

  included do
    helper_method :kept_keys
    # prima di load_and_authorize_resource, che assegna già i parametri al record
    before_action :check_edit_conflict, :only => %i[update ajax_update]
  end

  private

  def kept_keys
    params[:keep_theirs].respond_to?(:values) ? params[:keep_theirs].values.grep(String).reject(&:empty?).uniq : []
  end

  def check_edit_conflict
    type = controller_name.classify
    return unless params[:edit_version].to_s.match?(/\A\d+\z/) && RecordHistory::ITEMS.include?(type)
    attributes = params[type.underscore]
    record = type.constantize.find_by(:id => params[:id])
    return unless record && attributes.is_a?(ActionController::Parameters)

    # le scelte fatte nella pagina del confronto: { "c0" => "title", "c1" => "", ... }
    resolved = params[:keep_theirs].respond_to?(:values)
    kept_keys.each { |key| EditConflict.keep_current(record, attributes, key) }

    version = EditConflict.version_of(record)
    conflict = EditConflict.new(record, attributes, params[:edit_version].to_i, current_user)
    return if conflict.changes.empty? && !resolved

    if conflict.any?
      @edit_conflict, @edit_version = conflict, version
      # la finestra dell'albero dei complessi riceve la pagina con AJAX, che mostra solo le risposte riuscite
      return render(:partial => 'shared/edit_conflict', :layout => false) if request.xhr?
      return render('shared/edit_conflict_page', :status => :conflict)
    end

    conflict.merge!
    return if conflict.changes.empty?
    message = "Mentre la scheda era aperta l'ha modificata anche #{conflict.authors}: le sue modifiche sono state conservate insieme alle tue."
    request.xhr? ? flash.now[:warning] = message : flash[:warning] = message
  end
end
