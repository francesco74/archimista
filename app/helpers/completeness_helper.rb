# Stato di completezza delle schede (HasCompleteness)
module CompletenessHelper
  def completeness_label(state)
    t(state.presence || HasCompleteness::NONE, :scope => 'completeness_states')
  end

  def completeness_badge(state)
    content_tag(:span, completeness_label(state), :class => "badge am-badge-state am-badge-#{state}") if state.present?
  end

  def completeness_options(selected = nil)
    options_for_select([[completeness_label(nil), ""]] + HasCompleteness::STATES.map { |state| [completeness_label(state), state] }, selected)
  end

  # Nei form delle schede
  def completeness_field(record)
    name = record.model_name.param_key
    label_tag("#{name}_completeness", t('completeness')) + select_tag("#{name}[completeness]", completeness_options(record.completeness), :id => "#{name}_completeness")
  end

  # Negli elenchi e nella ricerca
  def completeness_filter(html_options = {})
    states = HasCompleteness::STATES + [HasCompleteness::NONE]
    select_tag(:completeness, options_for_select([["tutti gli stati", ""]] + states.map { |state| [completeness_label(state).downcase, state] }, params[:completeness]),
               { :class => "am-state-filter", :"aria-label" => t('completeness') }.merge(html_options))
  end

  # Elenco vuoto per via del filtro
  def no_records_with_completeness(all_path)
    return if params[:completeness].blank?
    content_tag(:p, safe_join(["Nessuna scheda con lo stato scelto. Vedi ", link_to("tutte le schede", all_path), "."]))
  end
end
