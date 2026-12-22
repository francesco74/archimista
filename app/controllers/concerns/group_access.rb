# Permessi per gruppo sui record indicati nella richiesta.
#
# Molte azioni non passano da CanCan (UnitsController, report, export, controlli di qualità)
# o usano id presi dai parametri (spostamenti, unioni, collegamenti, elenchi di id).
# Questo controllo, eseguito prima di ogni azione, risale al gruppo di ogni record indicato
# nei parametri e verifica che l'utente abbia un ruolo in quel gruppo:
# - lettura: qualsiasi ruolo nel gruppo;
# - modifica (richieste diverse da GET, o azioni GET che modificano): superadmin, admin o author.
# Il superadmin (in qualunque gruppo) vede e modifica tutto, come in Ability.
# I controlli di CanCan restano: questo si aggiunge, non li sostituisce.
module GroupAccess
  extend ActiveSupport::Concern

  WRITE_ROLES = %w[superadmin admin author].freeze

  # Parametri che indicano record, a qualsiasi livello (anche negli attributi annidati).
  GROUP_PARAM_MODELS = {
    'group_id' => 'Group',
    'fond_id' => 'Fond', 'root_fond_id' => 'Fond', 'ref_fond_id' => 'Fond', 'ref_root_fond_id' => 'Fond',
    'new_fond_id' => 'Fond', 'choosen_root_id' => 'Fond', 'new_root_id' => 'Fond',
    'unit_id' => 'Unit', 'unit_ids' => 'Unit',
    'creator_id' => 'Creator', 'related_creator_id' => 'Creator', 'custodian_id' => 'Custodian',
    'source_id' => 'Source', 'project_id' => 'Project', 'heading_id' => 'Heading',
    'anagraphic_id' => 'Anagraphic', 'institution_id' => 'Institution', 'document_form_id' => 'DocumentForm',
    'digital_object_ids' => 'DigitalObject', 'group_image_ids' => 'GroupImage'
  }.freeze

  # Parametri con significato proprio di un controller.
  GROUP_CONTROLLER_PARAM_MODELS = {
    'units' => { 'record_ids' => 'Unit', 'filter_ids' => 'Unit', 'new_parent_id' => 'Unit', 'parent_id' => 'Unit' },
    'fonds' => { 'new_parent_id' => 'Fond', 'parent_id' => 'Fond' },
    'digital_objects' => { 'list' => 'DigitalObject' },
    'group_images' => { 'list' => 'GroupImage' },
    'exports' => { 'units' => 'Unit', 'fonds' => 'Fond' },
    'search' => { 'fond_ids' => 'Fond' }
  }.freeze

  # Modello di params[:id] per controller (stringa) o per azione (hash, 'default' per le altre).
  GROUP_ID_MODELS = {
    'units' => 'Unit', 'fonds' => 'Fond', 'creators' => 'Creator', 'custodians' => 'Custodian',
    'sources' => 'Source', 'projects' => 'Project', 'editors' => 'Editor', 'headings' => 'Heading',
    'anagraphics' => 'Anagraphic', 'institutions' => 'Institution', 'document_forms' => 'DocumentForm',
    'digital_objects' => 'DigitalObject', 'imports' => 'Import', 'group_images' => 'GroupImage',
    'multiple_occours' => 'Source', 'groups' => 'Group',
    'reports' => { 'custodian' => 'Custodian', 'project' => 'Project', 'default' => 'Fond' },
    'quality_checks' => { 'creator' => 'Creator', 'custodian' => 'Custodian', 'default' => 'Fond' }
  }.freeze

  # Controller che leggono soltanto, anche con POST (report, export).
  GROUP_READ_ONLY_CONTROLLERS = %w[reports quality_checks exports exports_batch].freeze

  # Azioni GET che modificano dati.
  GROUP_WRITE_GET_ACTIONS = {
    'digital_objects' => %w[sort bulk_destroy],
    'group_images' => %w[sort bulk_destroy]
  }.freeze

  # Entità ammesse in related_entity / target_class.
  GROUP_RELATED_MODELS = %w[Fond Unit Creator Custodian Source Project].freeze

  included do
    before_action :authorize_group_params!, :unless => :devise_controller?
    helper_method :group_roles, :superadmin_user?
  end

  # { group_id => ruolo } dell'utente corrente
  def group_roles
    @group_roles ||= current_user.rel_user_groups.each_with_object({}) { |r, h| h[r.group_id] = r.role }
  end

  def superadmin_user?
    group_roles.values.include?('superadmin')
  end

  def group_access?(group_id, write)
    return true if superadmin_user?
    role = group_roles[group_id.to_i]
    role.present? && (!write || WRITE_ROLES.include?(role))
  end

  # Solleva CanCan::AccessDenied se uno dei record (model, ids) è di un gruppo non consentito.
  def authorize_group_records!(model_name, ids, write)
    ids = strict_group_ids(model_name, ids)
    return if ids.empty? || superadmin_user?
    groups_of_records(model_name, ids).each do |group_id|
      unless group_access?(group_id, write)
        logger.warn "Permessi: #{current_user.username} senza accesso (#{write ? 'modifica' : 'lettura'}) " \
                    "al gruppo #{group_id.inspect} tramite #{model_name} #{ids.first(10).join(',')}"
        raise CanCan::AccessDenied
      end
    end
  end

  private

  # Id interi dei parametri (anche liste separate da virgola). Un valore non vuoto che non è
  # un intero è rifiutato: prima veniva scartato, ma find("12abc") e i where(id: "12abc")
  # lo leggono come 12, così il record di un altro gruppo passava senza controllo, e il
  # valore intero finiva in qualche query costruita come stringa ("12) OR (1=1").
  GROUP_ID_FORMAT = /\A-?\d+\z/

  def strict_group_ids(model_name, values)
    Array(values).flat_map { |v| v.to_s.split(',') }.map(&:strip).reject(&:empty?).map do |v|
      unless GROUP_ID_FORMAT.match?(v)
        logger.warn "Permessi: #{current_user.username} ha indicato un id non valido per #{model_name}: #{v.inspect[0, 60]}"
        raise CanCan::AccessDenied
      end
      v.to_i
    end
  end

  def authorize_group_params!
    return unless current_user
    write = group_write_request?
    group_param_references.each { |model_name, ids| authorize_group_records!(model_name, ids, write) }
  end

  def group_write_request?
    return false if GROUP_READ_ONLY_CONTROLLERS.include?(controller_name)
    !request.get? || Array(GROUP_WRITE_GET_ACTIONS[controller_name]).include?(action_name)
  end

  # { 'Fond' => [id, ...], ... } dai parametri della richiesta
  def group_param_references
    refs = Hash.new { |h, k| h[k] = [] }
    id_model = GROUP_ID_MODELS[controller_name]
    id_model = id_model[action_name] || id_model['default'] if id_model.is_a?(Hash)
    # 'new': percorsi come /units/new/render_full_path, per una scheda non ancora salvata
    refs[id_model] << params[:id] if id_model && params[:id].present? && params[:id] != 'new'
    collect_group_references(params, nil, refs)
    refs
  end

  def collect_group_references(value, parent_key, refs)
    value = value.to_unsafe_h if value.is_a?(ActionController::Parameters)  # Rails 5: non è più un Hash
    case value
    when Hash
      extra = GROUP_CONTROLLER_PARAM_MODELS[controller_name] || {}
      value.each do |key, v|
        key = key.to_s
        model = extra[key] || GROUP_PARAM_MODELS[key]
        # parent_id sotto params[:fond] / params[:unit]
        model ||= parent_key.to_s.camelize if %w[parent_id new_parent_id].include?(key) && %w[fond unit].include?(parent_key.to_s)
        if model
          refs[model].concat(Array(v).select { |x| x.is_a?(String) || x.is_a?(Integer) })
        end
        collect_group_references(v, key, refs) if v.is_a?(Hash) || v.is_a?(Array) || v.is_a?(ActionController::Parameters)
      end
      # coppie tipo/id: oggetti digitali, entità collegate, export
      [%w[attachable_type attachable_id], %w[related_entity related_entity_id], %w[target_class target_id]].each do |type_key, id_key|
        next unless value[type_key].present? && value[id_key].present?
        name = value[type_key].to_s.singularize.camelize
        refs[name] << value[id_key].to_s if GROUP_RELATED_MODELS.include?(name)
      end
    when Array
      value.each { |v| collect_group_references(v, parent_key, refs) if v.is_a?(Hash) || v.is_a?(Array) || v.is_a?(ActionController::Parameters) }
    end
  end

  # Gruppi (distinti) dei record indicati; gli id inesistenti sono ignorati.
  def groups_of_records(model_name, ids)
    case model_name
    when 'Group'
      ids
    when 'Unit'
      Fond.joins("INNER JOIN units ON units.fond_id = fonds.id").where("units.id" => ids).distinct.pluck(:group_id)
    else
      model = model_name.safe_constantize
      raise ArgumentError, "Modello senza gruppo: #{model_name}" unless model && model.column_names.include?('group_id')
      model.where(:id => ids).distinct.pluck(:group_id)
    end
  end
end
