# Ricerca nelle schede del backoffice: unità, complessi, soggetti produttori e conservatori.
#
# La ricerca è fatta direttamente sul database (LIKE), non su un indice: nel backoffice si
# deve trovare subito anche quello che è appena stato salvato. Il confronto usa la collation
# delle colonne (utf8_unicode_ci), che non distingue maiuscole e lettere accentate.
#
# Una sola configurazione dei campi (FIELDS) serve sia alla query sia all'estratto mostrato
# nei risultati. Sono gli stessi gruppi di campi della ricerca di archivista
# (display_name, content, reference, notes, sc2), qui con anche i campi interni (note).
#
# Limiti per gruppo: solo complessi (e loro unità), soggetti produttori e conservatori che
# l'utente può leggere secondo CanCan (Ability), mai schede nel cestino.
class RecordSearch
  PER_PAGE = 20
  MAX_WORDS = 10
  MAX_FONDS = 50

  MODES = %w[all any phrase].freeze
  PUBLISHED = %w[1 0].freeze

  # campi testuali di tabelle collegate: { from:, key:, cols: }
  def self.rel(table, key, cols, from: table)
    { :from => from, :key => key.include?(".") ? key : "#{table}.#{key}",
      :cols => Array(cols).map { |c| c.include?(".") ? c : "#{table}.#{c}" } }
  end

  FIELDS = {
    "units" => {
      "display_name" => { :cols => %w[title] },
      "content" => { :cols => %w[content] },
      "reference" => { :cols => %w[reference_number tmp_reference_string folder_number file_number],
                       :rels => [rel("unit_identifiers", "unit_id", %w[identifier note]),
                                 rel("unit_other_reference_numbers", "unit_id", %w[other_reference_number note])] },
      "notes" => { :cols => %w[arrangement_note related_materials physical_description preservation preservation_note
                               restoration access_condition access_condition_note use_condition use_condition_note
                               extent medium physical_type unit_type physical_container_type physical_container_title
                               physical_container_number note] },
      "sc2" => { :rels => [rel("sc2s", "unit_id", %w[sgti cmmr lrc lrd mtce sdtt sdts dpgf ort]),
                           rel("sc2_textual_elements", "unit_id", "isri"),
                           rel("sc2_visual_elements", "unit_id", "stmd"),
                           rel("sc2_authors", "unit_id", %w[autn autr auta]),
                           rel("sc2_techniques", "unit_id", "mtct"),
                           rel("sc2_commissions", "unit_id", "cmmc"),
                           rel("sc2_commission_names", "sc2_commissions.unit_id", "cmmn",
                               :from => "sc2_commission_names INNER JOIN sc2_commissions ON sc2_commissions.id = sc2_commission_names.sc2_commission_id")] }
    },
    "fonds" => {
      "display_name" => { :cols => %w[name], :rels => [rel("fond_names", "fond_id", %w[name])] },
      "content" => { :cols => %w[description abstract history] },
      "reference" => { :rels => [rel("fond_identifiers", "fond_id", %w[identifier note])] },
      "notes" => { :cols => %w[extent arrangement_note related_materials access_condition access_condition_note
                               use_condition use_condition_note type_materials preservation preservation_note note],
                   :rels => [rel("fond_names", "fond_id", %w[note])] }
    },
    "creators" => {
      "display_name" => { :rels => [rel("creator_names", "creator_id", %w[name first_name last_name patronymic nickname])] },
      "content" => { :cols => %w[abstract history] },
      "reference" => { :rels => [rel("creator_identifiers", "creator_id", %w[identifier note])] },
      "notes" => { :cols => %w[residence legal_status note], :rels => [rel("creator_names", "creator_id", %w[note])] }
    },
    "custodians" => {
      "display_name" => { :rels => [rel("custodian_names", "custodian_id", %w[name])] },
      "content" => { :cols => %w[history holdings] },
      "reference" => { :rels => [rel("custodian_identifiers", "custodian_id", %w[identifier note])] },
      "notes" => { :cols => %w[legal_status owner contact_person administrative_structure collecting_policies
                               accessibility services],
                   :rels => [rel("custodian_names", "custodian_id", %w[note])] }
    }
  }.freeze

  FIELD_LABELS = {
    "display_name" => "titolo / denominazione",
    "content" => "contenuto / descrizione / storia",
    "reference" => "segnature e identificativi",
    "notes" => "altri campi e note",
    "sc2" => "schede SC2"
  }.freeze

  SCOPES = FIELDS.keys.freeze
  SCOPE_LABELS = { "units" => "Unità archivistiche", "fonds" => "Complessi archivistici",
                   "creators" => "Soggetti produttori", "custodians" => "Soggetti conservatori" }.freeze

  attr_reader :text, :mode, :field, :published, :completeness, :fond_ids, :words

  def initialize(ability, text:, mode: nil, field: nil, published: nil, completeness: nil, fond_ids: [])
    @ability = ability
    @text = text.to_s.squish.first(500)
    @mode = MODES.include?(mode) ? mode : "all"
    @field = FIELD_LABELS.key?(field) ? field : nil
    @published = PUBLISHED.include?(published.to_s) ? published.to_s : nil
    @completeness = (HasCompleteness::STATES + [HasCompleteness::NONE]).include?(completeness) ? completeness : nil
    @fond_ids = Array(fond_ids).filter_map { |id| Integer(id.to_s, 10) rescue nil }.select(&:positive?).uniq.first(MAX_FONDS)
    @words = @mode == "phrase" ? [@text].reject(&:blank?) : @text.split.uniq.first(MAX_WORDS)
  end

  def blank?
    @words.empty? && @fond_ids.empty? && @completeness.nil?
  end

  # ambiti in cui ha senso cercare con i filtri scelti
  def scopes
    list = SCOPES.dup
    list &= %w[units fonds] if @fond_ids.any?   # produttori e conservatori non stanno in un complesso
    list.select { |scope| @field.nil? || FIELDS[scope].key?(@field) }
  end

  def counts
    @counts ||= scopes.index_with { |scope| relation(scope).count }
  end

  def relation(scope)
    raise ArgumentError, scope unless SCOPES.include?(scope)
    table = scope
    base = send("#{scope}_base")
    base = base.where("#{table}.published" => @published == "1") if @published
    base = base.with_completeness(@completeness) if @completeness
    condition = text_condition(scope)
    condition ? base.where(condition) : base
  end

  # Estratto del primo campo (nell'ordine di FIELDS, titolo escluso) che contiene uno dei termini:
  # { record_id => [etichetta, testo] }
  def snippets(scope, ids)
    return {} if ids.empty? || @words.empty?
    texts = Hash.new { |h, k| h[k] = {} }
    # il titolo è già nel risultato (evidenziato): l'estratto serve per gli altri campi
    fields_for(scope).except("display_name").each do |name, spec|
      cols = Array(spec[:cols])
      if cols.any?
        scope.classify.constantize.unscoped.where(:id => ids).pluck(:id, *cols).each do |id, *values|
          (texts[id][name] ||= []).concat(values.map(&:to_s).reject(&:blank?))
        end
      end
      Array(spec[:rels]).each do |r|
        sql = "SELECT #{r[:key]}, CONCAT_WS(' ', #{r[:cols].join(', ')}) FROM #{r[:from]} WHERE #{r[:key]} IN (#{ids.map(&:to_i).join(',')})"
        ActiveRecord::Base.connection.select_rows(sql).each do |id, value|
          (texts[id.to_i][name] ||= []) << value.to_s if value.present?
        end
      end
    end
    ids.each_with_object({}) do |id, out|
      texts[id].each do |name, values|
        value = values.join(" — ")
        next unless matcher.match?(value)
        out[id] = [FIELD_LABELS[name], value]
        break
      end
    end
  end

  # Le parole cercate, per evidenziarle: come nel database, senza distinguere maiuscole
  # e lettere accentate ("citta" trova anche "città").
  ACCENTS = { "a" => "aàáâãäå", "e" => "eèéêë", "i" => "iìíîï", "o" => "oòóôõö", "u" => "uùúûü",
              "c" => "cç", "n" => "nñ", "y" => "yýÿ" }.freeze

  def matcher
    return nil if @words.empty?
    @matcher ||= begin
      parts = @words.map do |word|
        I18n.transliterate(word.downcase).chars.map do |ch|
          if ch == " " then "\\s+"
          elsif ACCENTS[ch] then "[#{ACCENTS[ch]}]"
          else Regexp.escape(ch)
          end
        end.join
      end
      Regexp.new(parts.join("|"), Regexp::IGNORECASE)
    end
  end

  private

  def fields_for(scope)
    FIELDS[scope].select { |name, _| @field.nil? || name == @field }
  end

  def readable_fonds
    Fond.accessible_by(@ability, :read).where(:trashed => false)
  end

  def fonds_base
    rel = readable_fonds
    rel = rel.where(:id => selected_subtree_ids) if @fond_ids.any?
    rel
  end

  def units_base
    rel = Unit.where(:fond_id => readable_fonds.select(:id))
    rel = rel.where(:fond_id => selected_subtree_ids) if @fond_ids.any?
    rel
  end

  def creators_base
    Creator.accessible_by(@ability, :read)
  end

  def custodians_base
    Custodian.accessible_by(@ability, :read)
  end

  # complessi scelti e tutti i loro sottocomplessi (solo quelli leggibili)
  def selected_subtree_ids
    @selected_subtree_ids ||= readable_fonds.where(:id => @fond_ids).flat_map(&:subtree_ids).uniq
  end

  # Condizione SQL: "all" = ogni parola in almeno un campo; "any" = almeno una parola;
  # "phrase" = la frase intera in un campo.
  def text_condition(scope)
    return nil if @words.empty?
    conn = ActiveRecord::Base.connection
    per_word = @words.map do |word|
      pattern = conn.quote("%#{word.gsub(/[\\%_]/) { |c| "\\#{c}" }}%")
      parts = []
      fields_for(scope).each_value do |spec|
        Array(spec[:cols]).each { |col| parts << "#{scope}.#{col} LIKE #{pattern}" }
        Array(spec[:rels]).each do |r|
          parts << "EXISTS (SELECT 1 FROM #{r[:from]} WHERE #{r[:key]} = #{scope}.id " \
                   "AND CONCAT_WS(' ', #{r[:cols].join(', ')}) LIKE #{pattern})"
        end
      end
      "(#{parts.join(' OR ')})"
    end
    Arel.sql(per_word.join(@mode == "any" ? " OR " : " AND "))
  end
end
