# Titoli e descrizioni degli oggetti digitali di una scheda (o di un intero complesso) compilati in
# blocco: modello, anteprima, conferma. Vedi DigitalObjectTitling.
class DigitalObjectTitlesController < ApplicationController
  PREVIEW_ROWS = 20

  before_action :find_owner

  def show
    @preview = titling if params[:preview].present? && valid_template?
  end

  def create
    return render(:show, :status => :unprocessable_entity) unless valid_template?
    count = titling.apply!(current_user)
    redirect_to polymorphic_path([@owner, :digital_objects_titles]),
                :notice => count == 1 ? "Compilato 1 oggetto digitale" : "Compilati #{helpers.number_with_delimiter(count)} oggetti digitali"
  end

  private

  def find_owner
    model, key = DigitalObjectsController::ATTACHABLE_MODELS.map { |name| [name, "#{name.underscore}_id"] }.
      find { |_, name| request.path_parameters.key?(name.to_sym) }
    # anche la pagina, che non modifica nulla, serve solo a chi può modificare
    authorize_group_records!(model, [request.path_parameters[key.to_sym]], true)
    @owner = model.constantize.find(request.path_parameters[key.to_sym])
  end

  def titling
    DigitalObjectTitling.new(@owner, :title => params[:title], :description => params[:description],
                             :tree => params[:tree] == '1', :overwrite => params[:overwrite] == '1')
  end

  def valid_template?
    unknown = DigitalObjectTitling.unknown_placeholders(params[:title], params[:description])
    @error = if params[:title].blank? && params[:description].blank?
      "Scrivi il modello del titolo o della descrizione."
    elsif unknown.any?
      "Voci sconosciute: #{unknown.map { |name| "{#{name}}" }.join(', ')}. Usa solo quelle dell'elenco."
    end
    @error.nil?
  end
end
