module RecordChangesHelper
  # Collegamento "Cronologia" nella scheda
  def history_link(record)
    return unless RecordHistory::ITEMS.include?(record.class.name) && record.persisted?
    link_to "Cronologia delle modifiche", record_changes_path(:item_type => record.class.name, :item_id => record.id), :class => "am-history-link"
  end

  def history_item_type(type)
    type.constantize.model_name.human
  end

  # Etichetta di un campo: quella della cronologia, del modello o generale
  def history_field(change, field)
    model = (change.part_type || change.item_type).underscore
    t("record_history.fields.#{field}", :default => [:"activerecord.attributes.#{model}.#{field}",
      :"activerecord.attributes.#{change.item_type.underscore}.#{field}", :"#{field}", field.humanize]).then do |label|
      label.is_a?(String) ? label : field.humanize
    end
  end

  def history_part(change)
    return if change.part_type.nil?
    name = t("record_history.parts.#{change.part_type.underscore}", :default => t("record_history.parts.special"))
    [name, change.part_label].compact.join(": ")
  end

  def history_value(field, value)
    case value
    when nil, "" then return content_tag(:span, "vuoto", :class => "am-muted-note")
    when true then "sì"
    when false then "no"
    else
      return completeness_label(value) if field == 'completeness' && HasCompleteness::STATES.include?(value)
      name = history_reference(field, value)
      truncate(name || value.to_s, :length => 1500, :separator => " ")
    end
  end

  private

  # il nome al posto del numero, per i campi che indicano un'altra scheda
  def history_reference(field, value)
    @history_references ||= {}
    @history_references[[field, value]] ||= case field
      when 'fond_id' then Fond.where(:id => value).pick(:name)
      when 'group_id' then Group.where(:id => value).pick(:short_name)
      when 'ancestry' then value.to_s.split('/').last.then { |id| Fond.where(:id => id).pick(:name) if @history_change&.item_type == 'Fond' }
    end
  end
end
