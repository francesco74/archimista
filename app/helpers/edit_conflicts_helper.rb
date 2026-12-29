module EditConflictsHelper
  # Nei form: a che punto era la cronologia della scheda quando è stata aperta (vedi EditConflict).
  # Se il salvataggio non è riuscito resta il valore di partenza.
  def edit_version_field(record)
    return if record.new_record?
    version = params[:edit_version] if record.errors.any?
    hidden_field_tag :edit_version, version || EditConflict.version_of(record), :id => nil
  end

  # I parametri di una richiesta come campi nascosti, per ripeterla
  def params_as_hidden_fields(value, name = nil)
    case value
    when Hash
      safe_join(value.map { |key, item| params_as_hidden_fields(item, name ? "#{name}[#{key}]" : key) })
    when Array
      safe_join(value.map { |item| params_as_hidden_fields(item, "#{name}[]") })
    else
      hidden_field_tag(name, value, :id => nil)
    end
  end

  def edit_conflict_hidden_fields
    request_params = request.request_parameters.except('_method', 'authenticity_token', 'utf8', 'edit_version', 'keep_theirs')
    kept = kept_keys | @edit_conflict.kept.map(&:key)
    safe_join([params_as_hidden_fields(request_params), hidden_field_tag(:edit_version, @edit_version, :id => nil),
               safe_join(kept.each_with_index.map { |key, i| hidden_field_tag("keep_theirs[k#{i}]", key, :id => nil) })])
  end

  def edit_conflict_field_label(name)
    @edit_conflict_label ||= RecordChange.new(:item_type => @edit_conflict.record.class.name)
    history_field(@edit_conflict_label, name)
  end

  def edit_conflict_part_label(type)
    t("record_history.parts.#{type.underscore}", :default => t("record_history.parts.special"))
  end

  # Modifiche degli altri alle righe di quel tipo
  def edit_conflict_part_changes(type)
    @edit_conflict.changes.select { |change| change.part_type == type }
  end
end
