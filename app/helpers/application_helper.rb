module ApplicationHelper

  # AssetTagHelper
  # Bootstrap Italia (linee guida Designers Italia) al posto di Bootstrap 2; bs2-compat tiene
  # funzionanti le viste non ancora convertite; archimista è il tema (dopo i fogli storici).
  def default_stylesheets
    safe_join([
      stylesheet_link_tag(public_asset("/bootstrap-italia/css/bootstrap-italia.min.css")),
      stylesheet_link_tag("jquery-ui-1.13.3", "bs2-compat", "master", "markitup", "magnific-popup", "pagination")
    ], "\n")
  end

  def theme_stylesheet
    stylesheet_link_tag "archimista"
  end

  # Icona di Bootstrap Italia (sprite SVG)
  def it_icon(name, css = nil)
    href = "#{public_asset('/bootstrap-italia/svg/sprites.svg')}#it-#{name}"
    content_tag(:svg, tag.use(href: href), class: ["icon", css].compact.join(" "), 'aria-hidden': "true", focusable: "false")
  end

  # Icona per un pulsante senza testo visibile: il testo resta per i lettori di schermo.
  def it_icon_label(name, label)
    it_icon(name, "icon-xs") + content_tag(:span, label, class: "visually-hidden")
  end

  # Filtri sopra un elenco (Tutti / Ente / Persona..., Attivi / Non attivi).
  # items: [etichetta, url, conteggio (o nil), attivo?, disattivato?]
  def am_filters(items, label: "Filtra l'elenco")
    content_tag(:nav, class: "am-filters", "aria-label": label) do
      content_tag(:ul) do
        safe_join(items.map do |text, url, count, current, disabled|
          inner = safe_join([text, (content_tag(:span, number_with_delimiter(count), class: "am-filter-count") unless count.nil?)].compact, " ")
          content_tag(:li) do
            if current
              content_tag(:span, inner, class: "am-filter is-current", "aria-current": "true")
            elsif disabled
              content_tag(:span, inner, class: "am-filter is-disabled")
            else
              link_to(inner, url, class: "am-filter")
            end
          end
        end)
      end
    end
  end

  # Stato di pubblicazione negli elenchi: etichetta colorata (testo, non solo colore)
  def publication_badge(published)
    if published
      content_tag(:span, t('published'), class: "badge am-badge-published")
    else
      content_tag(:span, t('unpublished'), class: "badge am-badge-unpublished")
    end
  end

  # File in public/ con "?v=" e l'impronta del contenuto
  def public_asset(path)
    PublicFolderAssets.versioned(path)
  end

  # Menu principale (Bootstrap Italia)
  def main_nav_link(label, path, active = false)
    content_tag(:li, class: "nav-item") do
      link_to(content_tag(:span, label), path, class: ["nav-link", ("active" if active)].compact.join(" "),
              "aria-current": (active ? "page" : nil))
    end
  end

  # Voce con sottomenu; attiva se il controller corrente è tra quelli indicati
  def main_nav_dropdown(id, label, controllers, &block)
    active = controllers.include?(controller_name)
    content_tag(:li, class: "nav-item dropdown") do
      toggle = link_to("#", id: id, class: ["nav-link", "dropdown-toggle", ("active" if active)].compact.join(" "),
                       role: "button", "data-bs-toggle": "dropdown", "aria-expanded": "false") do
        safe_join([content_tag(:span, label), it_icon("expand", "icon-xs")])
      end
      menu = content_tag(:div, class: "dropdown-menu", "aria-labelledby": id) do
        content_tag(:div, class: "link-list-wrapper") { content_tag(:ul, class: "link-list", &block) }
      end
      toggle + menu
    end
  end

  def main_nav_item(label, path)
    content_tag(:li) { link_to(content_tag(:span, label), path, class: "dropdown-item list-item") }
  end

  def main_nav_divider
    content_tag(:li) { content_tag(:span, "", class: "divider") }
  end

  # Ente indicato in Strumenti > "Sito pubblico" (lo stesso di ArchiVista)
  def header_owner_name
    SiteSetting.first&.owner_name.presence
  rescue ActiveRecord::StatementInvalid
    nil
  end

  # Impostazioni di "Sito pubblico" con un logo, o nil (anche se la tabella non c'è ancora:
  # migrazioni non eseguite)
  def site_setting_with_logo
    site = SiteSetting.first
    site if site && site.logo.present?
  rescue ActiveRecord::StatementInvalid
    nil
  end

  # LayoutHelper
  def body_id
    actions = %w[treeview gridview]
    body_id = actions.include?(action_name) ? raw(' id="' + action_name + '"') : nil
  end

  def container_id
    actions = %w[new create show edit update new_iccd edit_iccd show_iccd]
    container_id = actions.include?(action_name) ? raw(' id="record-container"') : nil
  end

  def container_class(value)
    content_for(:container_class) { value }
  end

  def row_class(container_class)
    container_class == "container-fluid" ? "row-fluid" : "row"
  end

  # StatusBarContext
  # Briciole di pane (Bootstrap Italia) nella barra di stato.
  # crumbs: elementi già pronti (breadcrumb_item) o coppie [etichetta, url]; l'ultimo è la pagina corrente
  def am_breadcrumb(*crumbs)
    items = crumbs.compact
    content_tag(:nav, class: "breadcrumb-container am-breadcrumb", "aria-label": "Percorso") do
      content_tag(:ol, class: "breadcrumb") do
        safe_join(items.each_with_index.map do |item, i|
          last = i == items.size - 1
          item.is_a?(Array) ? breadcrumb_item(item[0], (item[1] unless last), current: last) : item
        end)
      end
    end
  end

  def breadcrumb_item(label, url = nil, current: false)
    if current
      content_tag(:li, label, class: "breadcrumb-item active", "aria-current": "page")
    else
      content_tag(:li, class: "breadcrumb-item") do
        safe_join([url ? link_to(label, url) : label, breadcrumb_separator])
      end
    end
  end

  def breadcrumb_separator
    content_tag(:span, "/", class: "separator", "aria-hidden": "true")
  end

  # Complessi archivistici / livello / livello...: ogni livello porta all'elenco delle sue unità
  def units_breadcrumb_levels(fond, link_last: true)
    levels = fond.path_items
    safe_join([breadcrumb_item(t('fonds'), fonds_path)] +
      levels.each_with_index.map do |item, i|
        breadcrumb_item(item.name, (fond_units_path(item.id) if link_last || i < levels.size - 1))
      end)
  end

  # Barra di stato generica: Sezione (link all'elenco) / scheda / azione
  def status_bar_breadcrumb
    section   = t(controller_name)
    index_url = (url_for(controller: controller_name, action: "index", only_path: true) rescue nil)
    return am_breadcrumb([section, nil]) if %w[index list all disabled].include?(action_name) || index_url.nil?

    record = instance_variable_get("@#{controller_name.singularize}")
    name   = record_crumb_name(record)
    record_url = (polymorphic_path(record) rescue nil) if record&.persisted?

    case action_name
    when "new", "create" then am_breadcrumb [section, index_url], ["Nuova scheda", nil]
    when "show"          then am_breadcrumb [section, index_url], [name || t("show_record"), nil]
    when "treeview"
      treeview_breadcrumb(section, index_url, record, name)
    when "edit", "update"
      name ? am_breadcrumb([section, index_url], [name, record_url], ["Modifica", nil]) :
             am_breadcrumb([section, index_url], [t("edit_record"), nil])
    else
      name ? am_breadcrumb([section, index_url], [name, nil]) : am_breadcrumb([section, nil])
    end
  end

  # Albero del complesso: anche i livelli superiori, ciascuno verso il proprio albero. Quando si
  # sceglie un altro livello fonds-treeview.js riscrive le briciole am-tree-level.
  def treeview_breadcrumb(section, index_url, fond, name)
    level = lambda do |label, url|
      content_tag(:li, class: "breadcrumb-item am-tree-level") { safe_join([link_to(label, url), breadcrumb_separator]) }
    end
    ancestors = fond.path_items.to_a[0..-2].map do |item|
      level.call(truncate(item.name.to_s.squish, length: 70, separator: " "), treeview_fond_path(item.id))
    end
    am_breadcrumb [section, index_url], *ancestors, level.call(name || t("show_record"), fond_path(fond)), ["Modifica", nil]
  end

  def record_crumb_name(record)
    return nil if record.nil? || !record.respond_to?(:persisted?) || !record.persisted?
    name = %i[display_name name short_title title full_name username].lazy.
      map { |m| record.try(m) }.find { |v| v.is_a?(String) && v.present? }
    name && truncate(name.squish, length: 70, separator: " ")
  end

  # Percorso della scheda a cui sono collegati oggetti digitali o immagini. Unità e complessi
  # hanno tutta la gerarchia, come nelle loro schede; le altre schede: Sezione / scheda.
  def owner_crumbs(owner, record_url)
    case owner
    when Unit
      return safe_join([units_breadcrumb_levels(owner.fond),
                        breadcrumb_item(t('listing_units'), fond_units_path(owner.fond_id)),
                        breadcrumb_item(unit_crumb_title(owner), record_url)])
    when Fond
      levels = owner.path_items.to_a
      return safe_join([breadcrumb_item(t('fonds'), fonds_path)] +
        levels[0..-2].map { |level| breadcrumb_item(truncate(level.name.to_s.squish, length: 70, separator: " "), fond_path(level.id)) } +
        [breadcrumb_item(truncate(owner.name.to_s.squish, length: 70, separator: " "), record_url)])
    end
    section_url = (polymorphic_path(owner.class) rescue nil)
    name = owner.try(:display_name).presence || owner.try(:name).to_s
    safe_join([breadcrumb_item(t(owner.class.name.underscore.pluralize), section_url),
               breadcrumb_item(truncate(name.squish, length: 70, separator: " "), record_url)])
  end

  def unit_crumb_title(unit)
    title = unit.title.to_s.squish.presence || "Unità #{unit.sequence_number}"
    truncate(title, length: 70, separator: " ")
  end

  def path_separator
    raw('<span class="divider">/</span>')
  end

  # Percorso "a / b / c": ogni elemento passa da sanitize (niente script, entità e formattazione
  # semplice conservate), il separatore resta HTML.
  def safe_path(items)
    safe_join(Array(items).map { |i| i.nil? || i.html_safe? ? i : sanitize(i.to_s) }, path_separator)
  end

  # Testo Textile (RedCloth) -> HTML ripulito con sanitize, marcato come sicuro.
  # Sigle di blocco Textile a inizio riga ("p. ", "h3. ", "bq. "...): nei dati archivistici sono
  # abbreviazioni ("p. 1" = pagina 1) e RedCloth le toglieva. Lo spazio diventa un'entità, così
  # restano testo. Nessuna barra di Archimista inserisce queste sigle.
  TEXTILE_BLOCK_SIGNATURE = /^(p|h[1-6]|bq|bc|pre|fn\d+|notextile|clear|dl|table)([<>=()\[\]{}\w\-#.]*)\. /

  def textilize(text)
    return "" if text.nil?
    text = text.to_s.gsub(TEXTILE_BLOCK_SIGNATURE) { "#{$1}#{$2}.&#32;" }
    sanitize(RedCloth.new(text).to_html)
  end

  def status_bar_context
    label = case action_name
    when 'index' then nil
    when 'list' then nil
    when 'new' then 'new_record'
    when 'edit', 'treeview' then 'edit_record'
    when 'show' then 'show_record'
    end

    context = ["#{t(controller_name)}"]
    context << "#{t(label)}" unless label.nil?
    raw(context.join(path_separator))
  end

  # UrlHelper
  def active_if(condition)
    ' class ="active"' if condition == true
  end

  def link_to_index(name, target)
    link_to(name, target, :class => "to-index")
  end

  def edit_object_path(object)
    edit_or_treeview = controller_name == "fonds" ? "treeview" : "edit"
    send("#{edit_or_treeview}_#{object.class.name.underscore.downcase}_path", object)
  end

  def add_child_link(name, association, replace_reference_string=nil)
    link_to(name, "javascript:void(0)", :class => "add_child", :"data-association" => association, :replace_reference => replace_reference_string)
  end

  def add_child_link_anag(name, association, replace_reference_string=nil)
    link_to(name, "javascript:void(0)", :class => "add_child anag_child", :"data-association" => association, :replace_reference => replace_reference_string)
  end

  # Indirizzo dell'immagine sul server IIIF (Cantaloupe): IIIF_SERVER_URL seguito dal percorso
  # del file originale con le "/" codificate (%2f). Senza il ?timestamp di Paperclip, che
  # romperebbe gli indirizzi .../info.json dei visualizzatori. nil se il server non è configurato.
  def iiif_image_url(digital_object)
    base = ENV['IIIF_SERVER_URL'].to_s.strip
    return nil if base.empty?
    base + digital_object.asset.url(:original, timestamp: false).delete_prefix('/').gsub('/', '%2f')
  end

  # Testo di un link seguito dal numero di elementi (oggetti digitali, immagini), se ce ne sono
  def label_with_count(label, count)
    return label if count.to_i.zero?
    safe_join([label, " ", content_tag(:span, count, class: "badge am-count")])
  end

  def link_to_digital_objects_by_count(digital_objects_count, name, object, html_options = {})
    target_link = if digital_objects_count > 0
      polymorphic_path([object, :digital_objects])
    else
      new_polymorphic_path([object, :digital_object])
    end
    link_to(name, target_link, html_options)
  end

  def link_to_carousel_images_by_count(carousel_images_count, name, object, html_options = {})
    target_link = if carousel_images_count > 0
      group_group_carousel_images_path(object)
    else
      new_group_group_carousel_image_path(object)
    end
    link_to(name, target_link, html_options)
  end
  def link_to_logo_images_by_count(logo_images_count, name, object, html_options = {})
    target_link = if logo_images_count > 0
      group_group_logo_images_path(object)
    else
      new_group_group_logo_image_path(object)
    end
    link_to(name, target_link, html_options)
  end

  # Sortable Columns
  def sortable(column, title = nil)
    title ||= column.titleize
    css_class = (column == sort_column) ? "current #{sort_direction}" : nil
    direction = (column == sort_column && sort_direction == "asc") ? "desc" : "asc"
    link_to title, url_for(request.path_parameters.merge(current_query_params(:sort => column, :direction => direction))), {:class => css_class}
  end

  # Parametri della query string attuale, per i link "stessa pagina con un'opzione diversa".
  # Rails 5 non accetta più params (non filtrati) negli helper di URL: si prendono solo i
  # parametri della query, senza le opzioni che cambierebbero host o protocollo del link.
  URL_OPTION_KEYS = %w[host protocol port domain subdomain tld_length only_path script_name
                       anchor trailing_slash user password params controller action].freeze
  def current_query_params(extra = {})
    request.query_parameters.except(*URL_OPTION_KEYS).symbolize_keys.merge(extra)
  end

  # Inline CSS
  def css_size_by_cookie(property, default_value, increment = 0)
    if cookies[property.to_sym].blank?
      default_value + "px"
    else
      (cookies[property.to_sym].to_i + increment).to_s + "px"
    end
  end

  # FormOptionsHelper
  def terms_select(f, list_name, options={}, html_options={})
    attribute = list_name.split('.')[1]
    f.select(attribute, @terms.select {|l| l.vocabulary_name == "#{list_name}"}.map {|a| [ t(a.term_key), a.term_value ]}, options, html_options)
  end

  def iccd_terms_select(f, list_name, term_scope = nil, options={}, html_options={})
    attribute = list_name.split('.')[1]
    f.select(attribute, @iccd_terms.select {|l| l.vocabulary_name == "#{list_name}" && l.term_scope == term_scope}.map {|a| [ a.term_key, a.term_value ]}, options, html_options)
  end

  def rel_user_groups_select(rel_user_groups)
    rel_user_groups.includes(:group).map {|p| [p.group.name, p.group_id] }
  end
  
  def list_db_value_to_view_value(voc_terms, list_name, term_value)
    op_value = term_value
    if (!term_value.nil? && term_value != "")
      if (voc_terms.nil?)
        voc_terms = Term.select("terms.*").joins(:vocabulary).where("vocabularies.name = '#{list_name}'")
      end
      if (!voc_terms.nil?)
        item = voc_terms.find_by term_value: term_value
        if (!item.nil?)
          term_key = item.term_key
          op_value = t(term_key)
        else
          op_value = term_value
        end
      end
    end
    return op_value
  end

  def sc2_terms_select(f, list_name, term_scope = nil, translation_key_prefix = nil, options={}, html_options={})
    attribute = list_name.split('.')[1]
    f.select(attribute, @sc2_terms.select {|l| l.vocabulary_name == "#{list_name}" && l.term_scope == term_scope}.map {|a| [ t(!translation_key_prefix.nil? ? translation_key_prefix + "." + a.term_key : a.term_key, default: a.term_key), a.term_value ]}, options, html_options.merge({:data_voc_name => list_name}))
  end

  # Options for select heading_types
  def heading_types
    options_for_select(@terms.select {|l| l.vocabulary_name == "headings.heading_type"}.map {|a| [a.term_value, a.term_value]})
  end

  def anagraphic_types
    options_for_select(@terms.select {|l| l.vocabulary_name == "anagraphics.anagraphic_type"}.map {|a| [a.term_value, a.term_value]})
  end

  def required_marker
    "&nbsp;*&nbsp;"
  end

  # ShowHelpers

  # BlankField
  def blank_field
    raw('<span class="blank">' + t('blank_field') + '</span>')
  end

  # WarningField
  def warning_field
    raw('<span class="warning">' + t('warning_field') + '</span>')
  end

  # Show actions
  def build_or_retrieve(collection, attributes = {})
    if collection.blank?
      collection.build(attributes = {})
    else
      collection
    end
  end

  # ShowValue
  def show_value(value, options={})
    if value.present?
      # Le traduzioni sono testo dell'applicazione; i valori inseriti dagli utenti passano da
      # sanitize (resta la formattazione semplice, spariscono script e attributi on*)
      options == "t" ? raw(t(value)) : (value.html_safe? ? value : sanitize(value.to_s))
    else
      blank_field
    end
  end

  # Collegamento a un indirizzo inserito nelle schede (URL di complessi, unità, soggetti, progetti):
  # solo http/https. Un altro schema (javascript:, data:...), arrivato ad esempio da un import aef,
  # resta testo. link_to inoltre esegue l'escape delle virgolette nell'attributo href.
  SAFE_LINK_URL = %r{\Ahttps?://}i
  def external_link(url, text = url, options = {})
    url = url.to_s.strip
    return h(text) if APP_EDITION == "standalone" || !SAFE_LINK_URL.match?(url)
    link_to(text, url, { :target => "_blank", :rel => "noopener" }.merge(options))
  end

  # ShowItem
  def show_item(item, options=['', ''], translate=nil, is_apply_raw = true)
    if item.present?
      string = translate.present? ? t(item) : item
      string = options[0] + string + options[1]
      if is_apply_raw
        # options contiene markup dell'applicazione, item dati degli utenti: si ripulisce il tutto
        string = sanitize(string)
      end
    else
      string = ""
    end
    return string
  end

  # ShowEditor
  def show_editor(object)
    string = object.name.nil? ? "" : object.name
    string += " (#{object.qualifier})" unless object.qualifier.blank?
    string += ", #{object.editing_type}" unless object.editing_type.blank?
    string += ", #{l object.edited_at, :format => :long}" unless object.edited_at.blank?
    string
  end

  # NormalizeDateForEAD
  def normalize_date_for_ead(event)
    if event.equal_bounds?
      "#{normalize_bound event.start_date_from, event.start_date_format}"
    else
      "#{normalize_bound event.start_date_from, event.start_date_format}/#{normalize_bound event.end_date_from, event.end_date_format}"
    end
  end

  def normalize_bound(date, format)
    case format
    when 'Y'
      date.year.to_s
    when 'O'
      String.new
    else
      date.to_s.underscore.camelize
    end
  end

  # TextHelpers
  # Unescapes the entities for special characters that have been escaped by RedCloth.
  # For example: fond.description of "Archivio storico Arnoldo Mondadori Editore - AME"
  # OPTIMIZE: dubbio che sia ancora utile. Verificare !
  def textilize_with_entities(text, is_apply_raw = true)
    if !text.nil?
      if is_apply_raw
        s = raw(textilize(text).gsub("&amp;#", "&#"))
      else
        s = textilize(text).gsub("&amp;#", "&#")
      end
    else
      s = ""
    end
    return s
  end

  def formatted_source(source, is_apply_raw = true, is_rtf = false)
    if is_rtf
      if source.use_legacy?
        ft = source.legacy_description.gsub(/<C>|<N>|<T>|<CR>/i, '')
      else
        ft = [
          source.author,
          (source.title.present? ? "<em>" + source.title + "</em>" : nil),
          source.place,
          source.publisher,
          source.date_string
        ].
          delete_if{|fragment| fragment.blank?}.
          join(", ")
      end
    else
      if source.use_legacy?
        ft = h source.legacy_description.gsub(/<C>|<N>|<T>|<CR>/i, '')
      else
        ft = [
          h(source.author),
          (source.title.present? ? "<em>" + h(source.title) + "</em>" : nil),
          h(source.place),
          h(source.publisher),
          h(source.date_string)
        ].
          delete_if{|fragment| fragment.blank?}.
          join(", ")
      end
    end
    if is_apply_raw then ft = raw(ft) end
    return ft
  end

  def formatted_custodian_building(building)
    [
      building.address,
      building.postcode,
      building.city,
      building.country
    ].
      delete_if{|fragment| fragment.blank?}.
      join(" ")
  end

  def inline_short_sources(sources)
    text = []
    sources.each do |source|
      text << "[<em>#{source.short_title}</em>]"
    end
    text.join(", ")
  end

  # TODO: [1.x] rifare relations Required options:
  # - <tt>:f</tt> => main entity form builder
  # - <tt>:related_to</tt> => a symbol of the name of the target association,
  # - <tt>:related_through</tt> => a collection of the current association
  #   records, example @rel_creator_fonds (array of active record objects), if
  #   Fond has many creators through :rel_creator_fonds; if this local is not
  #   specified, an instance variable will be used, based on the name of the
  #   through association
  # - <tt>:selected_label</tt> => a lambda used to populate the visible value of
  #   every single related object; the association record is yielded to the
  #   block; this is required because in general retrieving the shown value is
  #   not trivial, and is specific to every type of association example: lambda
  #   { |through_record| through_record.creator.preferred_name.try(:name) }
  # - <tt>:available_related</tt> => the number of records available to be added
  #   to the relation
  #
  # Other requirements:
  # - the target model (Creator, for example), must have a method (or,
  #   preferably, a scope) that accepts a search string, which is given in
  #
  # Other options with defaults:
  # - <tt>:foreign_key</tt>, if provided, it will override the default (that is
  #   association_foreign_key)
  # - <tt>:excluded_ids</tt>, an id or an array of ids; if provided the records
  #   with these ids will be filtered out, and not be shown in the autocomplete
  #   or in the suggested list, even if present in the results;
  # - <tt>:cardinality</tt>, default 'unlimited', can be set at 1
  # - <tt>:suggested_list</tt>, if provided, will be used to create a list of
  #   preset suggestions
  # - <tt>:suggested_label</tt>, same principle of selected_label
  # - <tt>:suggested_threshold</tt>, required if :suggested_list have been
  #   specified, if the suggested_list size is greater than this, autocomplete
  #   will be used
  # - <tt>:autocompletion_controller</tt>, default is the same of the
  #   "related_to" option (example: "creators")
  # - <tt>:autocompletion_action</tt>, default is "list"; the action must return
  #   a json response, with an array of objects, and each object must have the
  #   property "id" and "value"; id is the id of the target association
  #   (creator, for example)
  def finalize_relation_options(f, relation_options)
    opts = relation_options
    # Parameters setup, based on given locals
    #
    # Example: related_to => :creators
    opts[:association]                = f.object.class.reflect_on_association(opts[:related_to].to_sym)
    # => Creator
    opts[:related_model]              = opts[:association].klass
    # => "creator_id"
    opts[:foreign_key]                ||= opts[:association].association_foreign_key
    opts[:through_association]        = opts[:association].through_reflection
    # => :rel_creator_fonds
    opts[:through_association_name]   = opts[:through_association].name
    # => RelCreatorFond
    opts[:through_model]              = opts[:through_association].klass
    # => rel_creator_fond (new_record? => true)
    opts[:through_record]             = opts[:through_model].new # to support the template item
    # => :creator
    opts[:source_association_name]    = opts[:association].source_reflection.name
    # => @rel_creator_fonds
    # default available, but should always be specified to use local variables
    # instead of inherited instance variables
    opts[:related_through]            ||= instance_variable_get("@#{opts[:source_association_name]}".to_sym)
    # => "creators"
    opts[:autocompletion_controller]  ||= opts[:related_to].to_s
    opts[:autocompletion_action]      ||= "list"
    opts[:variant]                    ||= 'autocomplete'
    opts[:suggested_threshold]        ||= nil
    opts[:excluded_ids]               ||= []
    opts[:suggested_list]             ||= nil
    opts[:cardinality]                ||= 'unlimited'
    opts[:available_related]          ||= 0
    opts[:selected_label]             ||= nil
    opts[:selected_label_short]       ||= nil
    opts[:selected_label_full]        ||= nil
    opts[:child_index]                ||= '_new_' # to support the template item
    opts[:fields_before]              ||= nil
    opts[:fields_after]               ||= nil
    opts
  end

  def default_relation_options_for( f, related_to, related_through )
    {
      :autocompletion_action => if current_user.is_multi_group_user?() then "list?group_id=" + current_ability.target_group_id.to_s else nil end,
      :related_to => related_to.to_sym,
      :related_through => related_through,
      :suggested_list => instance_variable_get("@suggested_#{related_to}".to_sym),
      :suggested_threshold => instance_variable_get("@#{related_to}_threshold".to_sym),
      :available_related => instance_variable_get("@available_#{related_to}".to_sym),
      :excluded_ids => f.object.send("#{related_to.to_s.singularize}_ids")
    }
  end

  def render_relation_for( f, related_to, related_through, opts={} )
    render  :partial => "shared/relations/relation",
      :locals => {
      :f => f,
      :relation_options =>  default_relation_options_for( f, related_to, related_through ).
        merge(opts)
    }
  end

end

