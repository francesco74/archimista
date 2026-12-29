# Ricerca nelle schede (vedi RecordSearch): unità, complessi, soggetti produttori e
# conservatori dei gruppi dell'utente, pubblicati e non.
class SearchController < ApplicationController
  def index
    @fond_choices = Fond.accessible_by(current_ability, :read).roots.where(:trashed => false).
      order(:name).pluck(:id, :name)
    @search = RecordSearch.new(current_ability,
      :text => params[:q], :mode => params[:mode], :field => params[:field],
      :published => params[:published], :completeness => params[:completeness],
      :fond_ids => Array(params[:fond_ids]) + [params[:fond_id]])
    @scope_fond = Fond.accessible_by(current_ability, :read).find_by(:id => params[:fond_id]) if params[:fond_id].present?
    return if @search.blank?

    @counts = @search.counts
    @scope = @search.scopes.include?(params[:scope]) ? params[:scope] : @counts.find { |_, n| n > 0 }&.first
    return unless @scope

    @results = prv_results(@scope).paginate(:page => params[:page], :per_page => RecordSearch::PER_PAGE)
    @snippets = @search.snippets(@scope, @results.map(&:id))
    @paths = prv_fond_paths(@results) if %w[units fonds].include?(@scope)
  end

  private

  def prv_results(scope)
    rel = @search.relation(scope)
    case scope
    when "units"
      rel.select("units.id, units.fond_id, units.title, units.reference_number, units.published, units.completeness, units.tsk").
        order("units.root_fond_id, units.sequence_number")
    when "fonds"
      rel.select("fonds.id, fonds.name, fonds.ancestry, fonds.published, fonds.completeness, fonds.fond_type").order("fonds.name")
    when "creators"
      rel.select("creators.id, creators.published, creators.completeness, " \
                 "(SELECT name FROM creator_names WHERE creator_names.creator_id = creators.id AND preferred = 1 LIMIT 1) AS display_label").
        order("display_label")
    when "custodians"
      rel.select("custodians.id, custodians.published, custodians.completeness, " \
                 "(SELECT name FROM custodian_names WHERE custodian_names.custodian_id = custodians.id AND preferred = 1 LIMIT 1) AS display_label").
        order("display_label")
    end
  end

  # percorso dei complessi ("Archivio X / Serie Y") per unità e sottocomplessi
  def prv_fond_paths(results)
    fond_ids = @scope == "units" ? results.map(&:fond_id) : results.map(&:id)
    fonds = Fond.where(:id => fond_ids.uniq).select(:id, :name, :ancestry).to_a
    names = Fond.where(:id => fonds.flat_map(&:path_ids).uniq).pluck(:id, :name).to_h
    fonds.to_h { |f| [f.id, f.path_ids.map { |id| names[id] }.compact.join(" / ")] }
  end
end
