# FIXME: custodian report => report vuoto se manca progetto

# TODO: valutare l'utilizzo di simple_format nelle viste

class ReportsController < ApplicationController
  UNITS_REPORT_ORDERS = %w[sequence_number reference_number tmp_reference_string]

  LIMIT_FOR_PREVIEW = 100

  def index
    @fonds = Fond.list.
      roots.
      accessible_by(current_ability, :read).
      active.
      default_order

    # TODO: al momento l'interfaccia gestisce massimo 100 record. Fare
    # live_search (anziché paginate) ?
    @custodians = Custodian.export_list.accessible_by(current_ability, :read)
    @projects = Project.export_list.accessible_by(current_ability, :read)

    if params[:q].present? && params[:f].present?
      @fond = Fond.find(params[:f])
      if @fond
        redirect_to :action => 'dashboard', :id => @fond
      end
    end
    if params[:q].present? && params[:c].present?
      @custodian = Custodian.find(params[:c])
      if @custodian
        redirect_to :action => 'custodian', :id => @custodian
      end
    end
    if params[:q].present? && params[:p].present?
      @project = Project.find(params[:p])
      if @project
        redirect_to :action => 'project', :id => @project
      end
    end

  end

  def dashboard
    @fond = Fond.includes([:preferred_event, :creators, :custodians]).find(params[:id])
    @units_count = @fond.active_descendant_units_count
  end

  def summary
# @fond risulta non assegnato, da cui il fatto che è stata aggiunta l'istruzione che lo inizializza. Non è chiaro come poteva funzionare nella precedente versione
    #@fonds = Fond.subtree_of(params[:id]).active.includes([:preferred_event]).order("sequence_number")
    base_ids = [params[:id].to_i]
    tree_ordered_ids = tree_array(base_ids)


    @fonds = Fond.subtree_of(params[:id]).active.includes([:preferred_event]).sort_by{|thing| tree_ordered_ids.index thing.id}
    @fond = Fond.find(params[:id])
    @root_fond_name = @fond.name
    
    respond_to do |format|
      format.html
      format.pdf do
        filename = pdf_init("summary.html")
        render :json => {:file => "#{filename}.pdf"}
      end
    end
  end

  def tree_array(ids)
     arr = []
     ids.each do |node, children|
      children = Fond.children_of(node).active.order("position").map(&:id)
      arr << node
      arr += tree_array(children) unless children.empty? || children.nil?
     end
     arr
  end

  def inventory
    extend ReportSupport

    # ----------------
    @report_settings = ReportSettings.new(nil, "inventory", "Inventario di complesso archivistico", "inventory", nil)

    ers = EntityReportSettings.new(:project, project_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:custodian, custodian_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:creator, creator_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:fond, fond_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:unit, unit_available_attributes_info, false)
    @report_settings.entity_add(ers)

    # ----------------
    @report_settings.initialize_entities_selected_attribute_names(params, cookies)

    #@fonds = Fond.subtree_of(params[:id]).active.
    #  includes([
    #    :other_names, :fond_langs, :fond_owners, :fond_urls, :fond_identifiers, :fond_editors, :preferred_event, :sources,
    #    [:projects => [:project_managers, :project_stakeholders, :project_urls]],
    #    [:units => [:preferred_event, :unit_damages, :unit_other_reference_numbers, :unit_langs, :unit_urls, :unit_identifiers, :sources, :unit_editors, :iccd_description, :iccd_tech_spec, :iccd_authors, :iccd_subjects, :iccd_damages]],
    #    [:creators => [:preferred_name, :preferred_event, :other_names, :creator_legal_statuses, :creator_urls, :creator_identifiers, :creator_activities, :sources, :creator_editors]],
    #    [:custodians =>  [:preferred_name, :other_names, :custodian_contacts, :custodian_urls, :custodian_identifiers, :custodian_headquarter, :custodian_other_buildings, :sources, :custodian_editors]]
    #  ]).
    #  order("sequence_number")

    base_ids = [params[:id].to_i]
    tree_ordered_ids = tree_array(base_ids)

    @fonds = Fond.subtree_of(params[:id]).active.includes([
        :other_names, :fond_langs, :fond_owners, :fond_urls, :fond_identifiers, :fond_editors, :preferred_event, :sources,
        [:projects => [:project_managers, :project_stakeholders, :project_urls]],
        [:units => [:preferred_event, :unit_damages, :unit_other_reference_numbers, :unit_langs, :unit_urls, :unit_identifiers, :sources, :unit_editors, :iccd_description, :iccd_tech_spec, :iccd_authors, :iccd_subjects, :iccd_damages]],
        [:creators => [:preferred_name, :preferred_event, :other_names, :creator_legal_statuses, :creator_urls, :creator_identifiers, :creator_activities, :sources, :creator_editors]],
        [:custodians =>  [:preferred_name, :other_names, :custodian_contacts, :custodian_urls, :custodian_identifiers, :custodian_headquarter, :custodian_other_buildings, :sources, :custodian_editors]]
      ]).sort_by{|thing| tree_ordered_ids.index thing.id}

    @root_fond = @fonds.first
    @display_sequence_numbers = Unit.display_sequence_numbers_of(@root_fond)

    respond_to do |format|
      format.html
      format.pdf do
        filename = pdf_init("inventory.html")
        render :json => {:file => "#{filename}.pdf"}
      end
      format.rtf do
        filename = "inventory-#{download_suffix}"
        @builder = RtfBuilder.new
        @builder.target_id = str2int(params[:id])
        @builder.dest_file = "#{Rails.root}/public/downloads/#{filename}.rtf"
        @builder.build_fond_rtf_file(params, cookies)
        render :json => {:file => "#{filename}.rtf"}
        return
      end
    end
  end

  def creators
# @fond risulta non assegnato, da cui il fatto che è stata aggiunta l'istruzione che lo inizializza. Non è chiaro come poteva funzionare nella precedente versione
    fonds =  Fond.subtree_of(params[:id]).active.includes([:creators => [:preferred_name, :preferred_event]]).order("sequence_number")
    @fond = fonds.find(params[:id])
    @root_fond_name = @fond.name

    ids = fonds.map(&:id).join(',')

    @creators  =  Creator.
      joins(:rel_creator_fonds).
      where("rel_creator_fonds.fond_id IN (#{ids})").
      includes([:preferred_name, :preferred_event]).uniq
    respond_to do |format|
      format.html
      format.pdf do
        filename = pdf_init("creators.html")
        render :json => {:file => "#{filename}.pdf"}
      end
    end
  end

  def units
    units_list("units.html")
  end

  def labels
    units_list("labels.html")
  end

  def project
    extend ReportSupport

    # ----------------
    @report_settings = ReportSettings.new(nil, "project", "report per progetto", "project", nil)

    ers = EntityReportSettings.new(:project, project_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:custodian, custodian_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:creator, creator_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:fond, fond_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:unit, unit_available_attributes_info, false)
    @report_settings.entity_add(ers)

    # ----------------
    @report_settings.initialize_entities_selected_attribute_names(params, cookies)

    @project = Project.includes([:project_managers, :project_stakeholders, :project_urls]).find(params[:id])
    fonds = @project.fonds.roots.active.includes(
        [:other_names, :fond_langs, :fond_owners, :fond_urls, :fond_identifiers, :fond_editors, :preferred_event, :sources,
          [:custodians => [:preferred_name, :other_names, :custodian_contacts, :custodian_urls, :custodian_identifiers, :custodian_headquarter, :custodian_other_buildings, :sources, :custodian_editors]],
          [:creators => [:preferred_name, :preferred_event, :other_names, :creator_legal_statuses, :creator_urls, :creator_identifiers, :creator_activities, :sources, :creator_editors]],
          [:units => [:preferred_event, :unit_damages, :unit_other_reference_numbers, :unit_langs, :unit_urls, :unit_identifiers, :sources, :unit_editors, :iccd_description, :iccd_tech_spec, :iccd_authors, :iccd_subjects, :iccd_damages]]
        ]
    )
    @custodians = []
    fonds.each do |fond|
      fond.custodians.each do |custodian|
        @custodians.push(custodian)
      end
    end
    @custodians = @custodians.uniq.sort{|a,b| a.display_name <=> b.display_name}

    respond_to do |format|
      format.html
      format.pdf do
        filename = pdf_init("project.html")
        render :json => {:file => "#{filename}.pdf"}
      end
      format.rtf do
        filename = "project-#{download_suffix}"
        @builder = RtfBuilder.new
        @builder.target_id = str2int(params[:id])
        @builder.dest_file = "#{Rails.root}/public/downloads/#{filename}.rtf"
        @builder.build_project_rtf_file(params, cookies)
        render :json => {:file => "#{filename}.rtf"}
      end
    end
  end

  def custodian
    extend ReportSupport

    # ----------------
    @report_settings = ReportSettings.new(nil, "custodian", "Report per conservatore", "custodian", nil)

    ers = EntityReportSettings.new(:custodian, custodian_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:project, project_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:creator, creator_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:fond, fond_available_attributes_info, false)
    @report_settings.entity_add(ers)

    ers = EntityReportSettings.new(:unit, unit_available_attributes_info, false)
    @report_settings.entity_add(ers)

    # ----------------
    @report_settings.initialize_entities_selected_attribute_names(params, cookies)

    @custodian = Custodian.includes([:preferred_name, :other_names, :custodian_contacts, :custodian_urls, :custodian_identifiers, :custodian_headquarter, :custodian_other_buildings, :sources, :custodian_editors]).find(params[:id])
    @fonds = @custodian.fonds.roots.active.includes(
        [:other_names, :fond_langs, :fond_owners, :fond_urls, :fond_identifiers, :fond_editors, :preferred_event, :sources,
          [:projects => [:project_managers, :project_stakeholders, :project_urls]],
          [:creators => [:preferred_name, :preferred_event, :other_names, :creator_legal_statuses, :creator_urls, :creator_identifiers, :creator_activities, :sources, :creator_editors]],
          [:units => [:preferred_event, :unit_damages, :unit_other_reference_numbers, :unit_langs, :unit_urls, :unit_identifiers, :sources, :unit_editors, :iccd_description, :iccd_tech_spec, :iccd_authors, :iccd_subjects, :iccd_damages]]
        ]
    )	
    @projects = []
    @fonds.each do |fond|
      fond.projects.each do |project|
        @projects.push(project)
      end
    end
    @projects = @projects.uniq

    respond_to do |format|
      format.html
      format.pdf do
        filename = pdf_init("custodian.html")
        render :json => {:file => "#{filename}.pdf"}
      end
      format.rtf do
        filename = "custodian-#{download_suffix}"
        @builder = RtfBuilder.new
        @builder.target_id = str2int(params[:id])
        @builder.dest_file = "#{Rails.root}/public/downloads/#{filename}.rtf"
        @builder.build_custodian_rtf_file(params, cookies)
        render :json => {:file => "#{filename}.rtf"}
      end
    end
  end

  def download
    file = safe_download_path(params[:file])
    return head(:not_found) if file.nil?
    send_file(file)
  end

  private

  def units_list(action)
    @fond = Fond.select("id, ancestry, name").find(params[:id])
    @display_sequence_numbers = Unit.display_sequence_numbers_of(@fond.root)
    params[:order] ||= "sequence_number"
    params[:mode] ||= "full"
    params[:subtree] ||= "1"

    conditionParam = "sequence_number IS NOT NULL"  # è inutile, viene poi riassegnato sempre
    includeParam = [:preferred_event]
    # params[:order] finisce nell'ORDER BY e la vista lo usa con unit.send: solo valori ammessi
    params[:order] = "sequence_number" unless UNITS_REPORT_ORDERS.include?(params[:order].to_s)
    orderParam = "units.#{params[:order]}"

    if params[:subtree] == "1"
      @subtree_ids = @fond.subtree.active.select("id").map(&:id)
      conditionParam = "#{:fond_id} IN (#{@subtree_ids.join(',')})"
    else
      conditionParam = "#{:fond_id} = #{@fond.id}"
    end

    @units_count = Unit.where(conditionParam).includes(includeParam).count()

    if params[:mode] == "preview"
      @units = Unit.where(conditionParam).includes(includeParam).order(orderParam).limit(LIMIT_FOR_PREVIEW)
    else
      @units = Unit.where(conditionParam).includes(includeParam).order(orderParam)
    end

    filename = "#{File.basename(action,'.*')}-#{download_suffix}"
    respond_to do |format|
      format.html
      format.pdf do
        filename = pdf_init(action)
        render :json => {:file => "#{filename}.pdf"}
      end
      format.csv do
        File.open("#{Rails.root}/public/downloads/#{filename}.csv", 'w') do |f|
          f.write(Unit.to_csv(@units, @fond.root.name, @display_sequence_numbers))
        end
        render :json => {:file => "#{filename}.csv"}
      end
      format.xls do
        File.open("#{Rails.root}/public/downloads/#{filename}.xls", 'w') do |f|
          f.write(render_to_string)
        end
        render :json => {:file => "#{filename}.xls"}
      end

    end
  end

  # Report PDF con Chromium headless (app/services/pdf_renderer.rb). Stesso aspetto dei PDF
  # prodotti finora con wkhtmltopdf: A4 verticale, margini di 10 mm, CSS di stampa
  # reports-print.css, con due aggiustamenti per Chromium che riproducono wkhtmltopdf:
  # - carattere DejaVu Sans (wkhtmltopdf ignorava il Georgia/serif del CSS);
  # - "non spezzare" vale solo per i blocchi più interni (una singola unità): il blocco che
  #   contiene un intero complesso è lungo molte pagine e Chromium lo sposterebbe a pagina
  #   nuova lasciando la precedente quasi vuota.
  PDF_EXTRA_CSS = 'body { font-family: "DejaVu Sans", sans-serif; } ' \
                  '.pbi_avoid:has(.pbi_avoid) { page-break-inside: auto !important; }'

  def pdf_init(action)
    prefix = File.basename(action, '.*')
    filename = "#{prefix}-#{download_suffix}"
    # "inventory.html" -> azione "inventory" in formato html (formato nel nome deprecato da Rails 6.1)
    body = render_to_string(:action => prefix, :formats => [:html], :layout => false)
    css = File.read(Rails.root.join("public", "stylesheets", "reports-print.css"))
    html = "<!DOCTYPE html>\n<html lang=\"it\"><head><meta charset=\"utf-8\">" \
           "<style>#{css}\n#{PDF_EXTRA_CSS}</style></head><body>#{body}</body></html>"
    PdfRenderer.render(html, Rails.root.join("public", "downloads", "#{filename}.pdf").to_s)
    filename
  end
end
