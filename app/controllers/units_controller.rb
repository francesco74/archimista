class UnitsController < ApplicationController
  helper_method :sort_column
  # FIXME: [1.x] iccd_unit subclass

  def current_ability
    if @current_ability.nil?
      if (current_user.is_multi_group_user?())
        # è stata inserita la gestione perché altre operazioni (ad es. list dei sources) per funzionare necessitano che per l'utente corrente, se multigruppo, sia specificato il gruppo da usare
        if (["edit"].include?(params[:action]))
          u = Unit.find(params[:id])
          f = Fond.find(u.fond_id)
          @current_ability ||= Ability.new(current_user, f.group_id)
        elsif (["index"].include?(params[:action]))
          @current_ability ||= Ability.new(current_user, -1)
        end
      end
    end
    if @current_ability.nil?
      @current_ability = super
    end
    return @current_ability
  end

  def gridview
    @fond                   = Fond.select("id, name, ancestry").find(params[:fond_id])
    @fond.go_to_unit        = Unit.find(flash[:go_to_unit_id]) if flash[:go_to_unit_id].present?
    @units_count            = @fond.active_descendant_units_count
    @vocabularies           = Unit.vocabularies_with_terms
    @root_fond              = @fond.root
    @vocabularies_sc2       = Unit.vocabularies_for_grid(sc2_terms)
    selected_attributes

  end

  def grid
    @fond                 = Fond.select("id, name, ancestry").find(params[:fond_id])
    @root_fond            = @fond.root
    @units                = Unit.units_for_grid(fond, params, selected_attributes)
    @display_sequence_numbers = Unit.display_sequence_numbers_of(@root_fond)

    hash_for_json_response = {
      :page         => @units.current_page,
      :records      => @units.total_entries,
      :rows         => Unit.jqgrid_rows(@units, selected_attributes, @display_sequence_numbers),
      :total        => @units.total_pages,
      :is_last_page => @units.current_page == @units.total_pages
    }

    respond_to do |format|
      format.json { render :json => hash_for_json_response }
    end
  end

  def add_rows
    # autore e date dal server (prima arrivavano da campi nascosti del form)
    now = Time.current
    rows_params = unit_params.merge(:created_by => current_user.id, :updated_by => current_user.id,
                                    :created_at => now, :updated_at => now)
    first_created = Unit.bulk_create( params[:number_of_rows], rows_params, :position_scope => [:fond_id, :ancestry], :sequence_number_scope => :fond_id )

    if first_created
      RecordChange.log(first_created.fond, 'bulk_add', :note => "Aggiunte #{params[:number_of_rows]} unità")
      flash[:go_to_unit_id] = first_created.id
      flash[:notice] = "Aggiunte #{params[:number_of_rows]} unità"
    else
      flash[:bulk_failed] = true
      flash[:alert] = "Non è stato possibile creare le nuove unità"
    end

    redirect_to (request.referrer || gridview_fond_units_url(params[:unit] && params[:unit][:fond_id])).split("?")[0]

  end

  def remove_rows
    @fond = Fond.find(params[:fond_id])

    number_of_destroyed_records = 0
    valid_and_saved             = false

    Fond.transaction do
      number_of_destroyed_records = Unit.bulk_delete(params[:record_ids])
      valid_and_saved = @fond.update_full_external_sequence
    end

    if valid_and_saved && number_of_destroyed_records > 0
      flash[:notice] = "Eliminate #{number_of_destroyed_records} unità"
    else
      flash[:alert] = "Errore: non è stato possibile rimuovere alcuna unità"
    end
    # OPTIMIZE: rivedere redirect: un po' spiazzante quando l'azione è innescata da page > 1
    redirect_back(fallback_location: root_path)
  end

  # Stato di completezza delle unità selezionate
  def set_completeness
    state = params[:completeness]
    return head(:bad_request) unless (HasCompleteness::STATES + [HasCompleteness::NONE]).include?(state)
    state = nil if state == HasCompleteness::NONE

    before = Unit.where(:id => Array(params[:record_ids])).pluck(:id, :completeness).to_h.reject { |_, old| old == state }
    Unit.transaction do
      Unit.where(:id => before.keys).update_all(:completeness => state, :updated_by => current_user.id, :updated_at => Time.current)
      RecordChange.log_many('Unit', before.keys, 'update', :details => before.transform_values { |old| { 'completeness' => [old, state] } })
    end
    flash[:notice] = "Stato di completezza aggiornato per #{before.size} unità"
    redirect_back(fallback_location: fond_units_path(params[:fond_id]))
  end

  def reorder_rows
    case unit_reordering.apply(current_user, reorder_description)
    when :ok
      flash[:notice] = "Ordine delle unità aggiornato. Per tornare all'ordine di prima: Riordina, poi Annulla l'ultimo riordino."
    when :unchanged
      flash[:notice] = "Le unità erano già in quest'ordine"
    else
      flash[:alert] = "Errore durante l'aggiornamento dell'ordine delle unità"
    end

    redirect_back(fallback_location: root_path)
  end

  # Anteprima del riordino, senza modificare nulla
  def reorder_preview
    render :partial => 'units/reorder_preview', :locals => { :preview => unit_reordering.preview }
  end

  # Annulla l'ultimo riordino del complesso di primo livello. reorder_id: quello che l'utente ha
  # visto nella finestra; se nel frattempo ce n'è stato un altro non si annulla quello sbagliato.
  def undo_reorder
    root_id = Fond.find(params[:fond_id]).root_id
    last = UnitReorder.last_undoable(root_id)
    if last && last.id == params[:reorder_id].to_i
      UnitReorder.find(last.id).undo!
      flash[:notice] = "Riordino annullato: le unità sono tornate nell'ordine precedente"
    else
      flash[:alert] = "Il riordino non si può annullare: è già stato annullato o ne è stato fatto un altro"
    end
    redirect_back(fallback_location: root_path)
  end

  def classify
    if Unit.classify(params[:record_ids], params[:new_fond_id])
      new_fond_name = Fond.select("name").find(params[:new_fond_id]).name

      count = 0
      root_unit_ids = Unit.find(params[:record_ids]).select {|r| r.ancestry_depth == 0}
      root_unit_ids.each do |u|
        count += u.subtree_ids.count
      end

      # OPTIMIZE: singolare/plurale nel notice
      flash[:notice] = "#{count} unità classificate sotto il livello: <strong>#{new_fond_name}</strong>"
    else
      flash[:alert] = "Errore durante la classificazione"
    end

    respond_to do |format|
      format.json { render :json => {:new_location => request.referrer} }
    end
  end

  def move
    @unit = Unit.find(params[:id])
    @siblings = @unit.siblings.where("fond_id = #{@unit.fond_id}").order(:position).to_a.delete_if{|e| e.id == @unit.id}

    @display_sequence_numbers = Unit.display_sequence_numbers_of(@unit.fond.root)
    render :partial => 'units/move', :locals => {:units => @siblings}, :object => @unit, :layout => false, :as => "object"
  end

  def move_up
    @unit = Unit.find(params[:id])
    @parent = @unit.parent

    Unit.transaction do
      @unit.ancestry = @parent.ancestry
      @unit.ancestry_depth = @parent.ancestry_depth
      @unit.position = Unit.prepare_position_by('position DESC').where({:ancestry => @parent.ancestry, :root_fond_id => @unit.fond.root.id}).first.position + 1
      @unit.save!

      Fond.find(@unit.root_fond_id).rebuild_external_sequence_by('position')
    end

    flash[:notice] = "Unità spostata correttamente"
    redirect_back(fallback_location: root_path)
  end

  def move_down
    @unit = Unit.find(params[:id])
    @old_parent = @unit.parent
    @new_parent = Unit.find(params[:new_parent_id])

    Unit.transaction do
      @unit.ancestry = @new_parent.ancestry.blank? ? @new_parent.id.to_s : @new_parent.ancestry + '/' + @new_parent.id.to_s
      @unit.ancestry_depth = @unit.ancestry_depth + 1
      @unit.position = Unit.prepare_position_by('position DESC').where({:ancestry => @new_parent.ancestry, :root_fond_id => @unit.fond.root.id}).first.position + 1
      @unit.save!

      Fond.find(@unit.root_fond_id).rebuild_external_sequence_by('position')
    end

    flash[:notice] = "Unità spostata correttamente"
    redirect_back(fallback_location: root_path)
  end

  def preferred_event
    @unit = Unit.find(params[:id])
    @events = @unit.events_for_view

    render :template => 'units/preferred_event', :layout => false
  end

  def update_event
    @unit = Unit.includes(:events).find(params[:id])
    @unit.attributes = unit_params

    respond_to do |format|
      if @unit.save
        preferred_event = @unit.events.to_a.find(&:preferred)
        hash_for_json_response =  preferred_event.
          attributes.
          merge({:full_display_date => preferred_event.full_display_date, :status => "success"})
        format.json { render :json => hash_for_json_response }
      else
        format.json { render :json => {:status => "failure", :msg => @unit.errors.to_json }}
      end
    end
  end

  def textfield_form
    @unit = Unit.find(params[:id])
    # Solo "unit[colonna]" con una colonna modificabile: il nome finisce in
    # @unit.send, quindi senza questo controllo si potevano chiamare metodi
    # arbitrari (ad es. unit[destroy]).
    column = params[:field].to_s[/\Aunit\[(\w+)\]\z/, 1]
    return head(:bad_request) unless column && GRID_EDITABLE_COLUMNS.call.include?(column)

    render :partial => 'units/gridview_textfield', :locals => {:field => "unit[#{column}]", :column => column}, :layout => false
  end

  def index
    fond

    if @fond
      @vocabularies = Unit.vocabularies_with_terms
      @root_fond = @fond.root
      @display_sequence_numbers = Unit.display_sequence_numbers_of(@root_fond)

      if @fond.is_root?
        if params[:top_level_only].present?
          @units = @fond.units
        else
          @units = @fond.descendant_units
        end
      else
        @units = Unit.where(Unit.arel_table[:fond_id].in(@fond.subtree_ids))
      end
      select_clause = "units.id, units.fond_id, units.position, units.sequence_number,
                    units.ancestry, units.ancestry_depth, units.published, units.completeness, units.tsk,
                    units.reference_number, units.tmp_reference_number, units.title,
                    unit_events.start_date_display AS preferred_start_date_display,
                    unit_events.end_date_display AS preferred_end_date_display,
                    unit_events.order_date AS preferred_order_date".squish
      join_clause = "LEFT OUTER JOIN unit_events ON units.id = unit_events.unit_id"
      where_clause = "units.sequence_number IS NOT NULL AND (unit_events.preferred = ? OR unit_events.preferred IS NULL)"
      order_clause = sort_column + ' ' + sort_direction
      if params[:do_not_paginate].present?
        @units = @units.
          search(params[:q]).
          with_completeness(params[:completeness]).
          select(select_clause).
          joins(join_clause).
          # :include => [:fond], # OPTIMIZE: esaminare attentamente. Forse migliora performance.
          where([where_clause, true]).
          order(order_clause)
      else
        @units = @units.
          search(params[:q]).
          with_completeness(params[:completeness]).
          select(select_clause).
          joins(join_clause).
          # :include => [:fond], # OPTIMIZE: esaminare attentamente. Forse migliora performance.
          where([where_clause, true]).
          order(order_clause).
          page(params[:page])
      end
    else
      redirect_to fonds_url
    end
  end

  def show_iccd
    @unit = Unit.find(params[:id])

    #OPTIMIZE: rivedere variabili di istanza e queries - forse events non serve
    @full_path = @unit.full_path
    @root_fond = @full_path.first
    @events = @unit.events_for_view
  end

  def show
    @unit = Unit.find(params[:id])

    #OPTIMIZE: rivedere variabili di istanza e queries - forse events non serve
    @full_path = @unit.full_path
    @root_fond = @full_path.first
    # @events = @unit.events_for_view
    respond_to do |format|
      format.html
      format.json { render :json => @unit.attributes }
    end
  end

  def render_full_path
    unit =  if params[:id] == 'new' || params[:id].to_i == 0
      Unit.new
    else
      Unit.find(params[:id])
    end

    unit.fond_id  = params[:fond_id] if params[:fond_id].present?
    full_path     = unit.fond ? unit.full_path : []

    render :partial => "units/full_path", :locals => {:unit => unit, :full_path => full_path}
  end

  def list_oa_mtc
    term = params[:term] || ""
    @iccd_terms_oa_mtc = IccdTermsOaMtc.select("distinct mtc as value").
      where(["LOWER(mtc) LIKE ?", "#{term}%"]).
      order('value').
      limit(10)
    respond_to do |format|
      format.json { render :json => @iccd_terms_oa_mtc.map(&:attributes) }
    end
  end

  def list_oa_ogtd
    term = params[:term] || ""
    @iccd_terms_oa_ogtd = IccdTermsOaOgtd.select("ogtd, ogtt").
      where(["LOWER(ogtd) LIKE ?", "#{term}%"]).
      order('ogtd, ogtt').
      limit(10)

    ActiveRecord::Base.include_root_in_json = false
    response = @iccd_terms_oa_ogtd.to_json(:methods => [:value], :only => :methods)

    respond_to do |format|
      format.json { render :json =>  response }
    end
  end

  def list_bdm_ogtd
    term = params[:term] || ""
    @iccd_terms_bdm_ogtd = IccdTermsBdmOgtd.select("ogtd as value").
      where(["LOWER(ogtd) LIKE ?", "#{term}%"]).
      order('ogtd').
      limit(10)
    ActiveRecord::Base.include_root_in_json = false
    response = @iccd_terms_bdm_ogtd.to_json(:methods => [:value], :only => :methods)

    respond_to do |format|
      format.json { render :json =>  response }
    end
  end

  def list_bdm_mtct
    term = params[:term] || ""
    @iccd_terms_bdm_mtct = IccdTermsBdmMtct.select("mtct as value").
      where(["LOWER(mtct) LIKE ?", "#{term}%"]).
      order('mtct').
      limit(10)
    ActiveRecord::Base.include_root_in_json = false
    response = @iccd_terms_bdm_mtct.to_json(:methods => [:value], :only => :methods)

    respond_to do |format|
      format.json { render :json =>  response }
    end
  end

  def list_bdm_mtcm
    term = params[:term] || ""
    @iccd_terms_bdm_mtcm = IccdTermsBdmMtcm.select("mtcm as value").
      where(["LOWER(mtcm) LIKE ?", "#{term}%"]).
      order('mtcm').
      limit(10)
    ActiveRecord::Base.include_root_in_json = false
    response = @iccd_terms_bdm_mtcm.to_json(:methods => [:value], :only => :methods)

    respond_to do |format|
      format.json { render :json =>  response }
    end
  end

  # OPTIMIZE: prevenire accesso via indirizzo a unit_id SSU.
  # Comunque il modello solleva giustamente errore e impedisce di creare U di livello 3
  def new
    terms
    iccd_terms
    sc2_terms
    langs
    fond
    parent

    @unit = if @fond
      Unit.new(:fond_id => @fond.id)
    elsif @parent
      Unit.new(:parent_id => @parent.id, :fond_id => @parent.fond_id)
    end
    @full_path = @unit.full_path
    @events = @unit.events_for_view

    setup_relation_collections
  end

  def new_iccd
    types = %w[F S D OA BDM]

    if params[:t] && types.include?(params[:t].upcase)
      @iccd_type = params[:t].upcase
    else
      @iccd_type = "F"
    end

    terms
    iccd_terms
    langs
    fond
    parent

    @unit = if @fond
      Unit.new(:fond_id => @fond.id, :tsk => flash[:tsk])
    elsif @parent
      @fond = Fond.find(@parent.fond_id)
      Unit.new(:parent_id => @parent.id, :fond_id => @parent.fond_id, :tsk => flash[:tsk])
    end
    @full_path = @unit.full_path
    @events = @unit.events_for_view

    #OPTIMIZE valutare se fare metodo in modello
    @rel_custodian = RelCustodianFond.find_by_fond_id(@fond.id)
    @custodian = Custodian.find(@rel_custodian.custodian_id) if @rel_custodian.present?

    setup_relation_collections
  end

  def edit_iccd
    types = %w[F S D OA BDM]

    if params[:t] && types.include?(params[:t].upcase)
      @iccd_type = params[:t].upcase
    else
      @iccd_type = "F"
    end

    terms
    iccd_terms
    langs
    @unit = Unit.find(params[:id])
    @fond = Fond.find(@unit.root_fond_id)

    #OPTIMIZE valutare se fare metodo in modello
    @rel_custodian = RelCustodianFond.find_by_fond_id(@fond.id)
    @custodian = Custodian.find(@rel_custodian.custodian_id) if @rel_custodian.present?
    #setup_relation_collections

    #OPTIMIZE: rivedere variabili di istanza e queries
    @full_path = @unit.full_path
    @root_fond = @full_path.first
    @events = @unit.events_for_view
  end

  def edit
    terms
    iccd_terms
    sc2_terms
    langs
    @unit = Unit.find(params[:id])

    setup_relation_collections

    #OPTIMIZE: rivedere variabili di istanza e queries
    @full_path = @unit.full_path
    @root_fond = @full_path.first
    @events = @unit.events_for_view
  end

  def create
    @unit = Unit.new(unit_params).tap do |unit|
      unit.created_by = current_user.id
      unit.updated_by = current_user.id
    end
    @full_path  = @unit.full_path
    @events     = @unit.events.sort_by(&:order_date)

    setup_relation_collections

    if @unit.save
      if params[:save_and_continue]
        redirect_to(edit_unit_url(@unit), :notice => 'Scheda creata')
      elsif params[:save_and_add_new]
        redirect_to(new_fond_unit_url(@unit.fond_id), :notice => 'Scheda creata')
      elsif params[:save_and_continue_iccd]
        flash[:notice] = 'Scheda creata'
        flash[:tsk] = @unit.tsk
        redirect_to(edit_iccd_unit_url(@unit) + "?t=#{@unit.tsk}")
      elsif params[:save_and_add_new_iccd]
        flash[:notice] = 'Scheda creata'
        flash[:tsk] = @unit.tsk
        redirect_to(new_iccd_fond_units_path(@unit.fond_id) + "?t=#{@unit.tsk}")
      elsif params[:show_iccd]
        redirect_to(show_iccd_unit_path(@unit))
      else
        redirect_to(@unit)
      end
    else
      terms
      iccd_terms
      sc2_terms
      langs
      @events = @unit.events_for_view if @events.empty?
      render :action => "new"
    end
  end

  def update
    @unit             = Unit.find(params[:id])
    @unit.updated_by  = current_user.id

    @full_path        = @unit.full_path
    @events           = @unit.events.sort_by(&:order_date)
    setup_relation_collections

    valid_and_saved = false
    Unit.transaction do
      @unit.update(unit_params)
      valid_and_saved = @unit.update_sequence_for_structural_root if @unit.valid?
    end

    # TODO: [Luca] vedere se creare action specfiche visto che questa è diventata un paciugo
    respond_to do |format|
      if valid_and_saved
        @root_fond = @unit.fond.root
        Unit.bulk_update_fonds_units_count(@root_fond.subtree_ids)

        if request.xhr?
          format.json { render :json => {:status => "success"} }
        else
          if params[:save_and_continue]
            format.html { redirect_to(edit_unit_url(@unit), :notice => 'Scheda aggiornata') }
          elsif params[:save_and_add_new]
            target_link = if @unit.is_root?
              new_fond_unit_url(@unit.fond_id)
            else
              new_unit_child_url(@unit.parent.id)
            end
            format.html { redirect_to(target_link) }
          elsif params[:save_and_continue_iccd]
            flash[:notice] = 'Scheda creata'
            format.html { redirect_to(edit_iccd_unit_path(@unit) + "?t=#{@unit.tsk}") }
          elsif params[:save_and_add_new_iccd]
            flash[:notice] = 'Scheda creata'
            flash[:tsk] = @unit.tsk
            format.html { redirect_to(new_iccd_fond_units_path(@unit.fond_id) + "?t=#{@unit.tsk}") }
          elsif params[:show_iccd]
            format.html { redirect_to(show_iccd_unit_path(@unit))}
          else
            format.html { redirect_to(@unit) }
          end
        end
      else
        terms
        iccd_terms
        sc2_terms
        langs
        # OPTIMIZE: dry!!!
        @full_path = @unit.full_path
        @root_fond = @full_path.first
        @events = @unit.events_for_view if @events.empty?
        format.html { render :action => "edit" }
      end
    end
  end

  def ajax_update
    attribute, value = unit_params.to_h.first
    # Il nome della colonna arriva dalla richiesta e finiva nel testo SQL: solo colonne
    # descrittive dell'unità (niente struttura dell'albero, gruppo, date, autori).
    attribute = attribute.to_s
    unless GRID_EDITABLE_COLUMNS.call.include?(attribute)
      return head(:unprocessable_entity)
    end

    unit = Unit.find(params[:id])
    before = unit[attribute]
    Unit.where({:id => params[:id]}).update_all(attribute => value)
    RecordChange.log(unit, 'update', :details => { attribute => [before, value] }) if before.to_s != value.to_s

    respond_to do |format|
      format.json { render :json => {:status => 'success'} }
    end
  end

  def destroy
    @unit = Unit.find(params[:id])
    @unit.destroy

    # OPTIMIZE: rivedere redirect
    redirect_to fond_units_url(@unit.root_fond_id), :notice => "Scheda eliminata"
  end

	def sc2_voc_list
		voc_name = params["voc"]
		voc_scope = params["scope"]
		is_voc_add_empty = params["add_empty"] == "1" ? true : false

		if voc_name != ""
      if voc_scope != ""
        sc2_terms = Sc2Term.joins(:sc2_vocabulary).
          select("term_key, term_value").
          where({ "sc2_vocabularies.name" => "#{voc_name}", :term_scope => "#{voc_scope}"}).
          order("position")
      else
        sc2_terms = Sc2Term.joins(:sc2_vocabulary).
          select("distinct term_key, term_value").
          where({ "sc2_vocabularies.name" => "#{voc_name}" }).
          order("term_key")
      end
			
			voc_terms = []
			if is_voc_add_empty
				voc_terms = [{ :term_key => "", :term_value => "" }]
			end
			voc_terms = voc_terms + sc2_terms.map {|a| { :term_key => a.term_key, :term_value => a.term_value } }

			respond_to do |format|
				format.json { render :json => { :status => "success", :values => voc_terms } }
			end
		else
			respond_to do |format|
				format.json { render :json => { :status => "error" } }
			end
		end
	end

  private

  def unit_reordering
    fond = Fond.find(params[:fond_id])
    ids = if params['include_subtree'] == "include_subtree"
      Fond.subtree_of(params[:fond_id]).map { |f| f.unit_ids.sort }
    else
      [safe_id_list(params['filter_ids']) & fond.unit_ids]
    end
    UnitReordering.new(fond, params['reorder_attributes'], ids)
  end

  # "Titolo, Data iniziale (decrescente)": per riconoscere il riordino da annullare
  def reorder_description
    Array(params['reorder_attributes']).filter_map do |field|
      name = field['attr_name'].to_s
      next if field['use_for_order'].blank? || name.blank?
      label = case name
        when 'reference_order' then "Segnatura in ordine numerico"
        when 'id' then "Ordine di inserimento"
        else t(name, :scope => field['table'] == 'unit_events' ? 'activerecord.attributes.unit_event' : 'activerecord.attributes.unit', :default => name)
      end
      field['direction'].to_s.casecmp?('desc') ? "#{label} (decrescente)" : label
    end.join(", ")
  end

  def fond
    @fond ||= Fond.find(params[:fond_id]) if params[:fond_id].present?
  end

  def parent
    @parent ||= Unit.find(params[:unit_id]) if params[:unit_id].present?
  end

  def setup_relation_collections
    return unless @unit

    relation_collections  :related => "sources", :through => "rel_unit_sources"
    relation_collections  :related => "headings", :through => "rel_unit_headings",
      :available => Heading.accessible_by(current_ability, :read).count('id')
    relation_collections  :related => "anagraphics", :through => "rel_unit_anagraphics",
      :available => Anagraphic.accessible_by(current_ability, :read).count('id')
  end

  def sort_column
    safe_sort_column(params[:sort], "sequence_number")
  end

  # Colonne modificabili da ajax_update (celle della griglia)
  GRID_PROTECTED_COLUMNS = %w[id fond_id root_fond_id ancestry ancestry_depth position sequence_number
                              created_at updated_at created_by updated_by db_source legacy_id
                              legacy_parent_unit_id legacy_root_fond_id legacy_parent_fond_id].freeze
  GRID_EDITABLE_COLUMNS = lambda { Unit.column_names - GRID_PROTECTED_COLUMNS }

  DEFAULT_GRID_ATTRIBUTES = %w[id sequence_number tmp_reference_string title preferred_event unit_type sc2_tsk].freeze

  def allowed_grid_attributes(values)
    allowed = Unit.column_names + %w[fond_name preferred_event]
    Array(values).map(&:to_s).select { |a| allowed.include?(a) }
  end

  def selected_attributes
    return @selected_attributes if defined? @selected_attributes

    # Il cookie è modificabile dall'utente: prima veniva letto con Marshal.load
    # (esecuzione di codice sul server). Ora è JSON e accetta solo colonne note.
    @selected_attributes = if params[:selected_attributes].present?
      attributes = allowed_grid_attributes(params[:selected_attributes])
      cookies.permanent[:selected_attributes] = JSON.generate(attributes)
      attributes
    elsif cookies[:selected_attributes].present?
      begin
        allowed_grid_attributes(JSON.parse(cookies[:selected_attributes]))
      rescue JSON::ParserError
        nil
      end
    end
    # Senza parametro né cookie (o con cookie illeggibile) si usano le colonne
    # predefinite della griglia (public/javascripts/archigrid/config.js).
    @selected_attributes = allowed_grid_attributes(DEFAULT_GRID_ATTRIBUTES) if @selected_attributes.blank?

    @selected_attributes
  end

    def unit_params
      without_server_managed(params.require(:unit).permit!)
    end

end

