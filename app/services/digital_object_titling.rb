# Titoli e descrizioni degli oggetti digitali compilati in blocco da un modello, ad esempio
# "{segnatura}, {tipo} {numero}" -> "Busta 12, immagine 3".
#
# owner: la scheda a cui sono allegati. Per un complesso, con tree: true, anche tutti gli oggetti dei
# livelli inferiori e delle loro unità. Di norma si compilano solo i campi vuoti (overwrite: false).
class DigitalObjectTitling
  PLACEHOLDERS = {
    'titolo'    => 'titolo o denominazione della scheda',
    'segnatura' => 'segnatura (solo per le unità)',
    'data'      => 'estremi cronologici',
    'complesso' => 'complesso archivistico dell\'unità',
    'tipo'      => 'immagine, documento PDF o video',
    'numero'    => 'posizione dell\'oggetto nella scheda: 1, 2, 3...',
    'totale'    => 'quanti oggetti ha la scheda',
    'file'      => 'nome del file, senza estensione'
  }.freeze
  DEFAULT_TITLE = '{segnatura}, {tipo} {numero}'.freeze
  TITLE_LIMIT = 255

  Row = Struct.new(:id, :owner_type, :owner_id, :old_title, :title, :old_description, :description, :file, keyword_init: true) do
    def title?;       title != old_title; end
    def description?; description != old_description; end
    def change?;      title? || description?; end
  end

  def self.unknown_placeholders(*templates)
    templates.join(' ').scan(/\{([^{}]*)\}/).flatten.uniq - PLACEHOLDERS.keys
  end

  def initialize(owner, title: nil, description: nil, tree: false, overwrite: false)
    @owner, @title, @description = owner, title.to_s.strip, description.to_s.strip
    @tree, @overwrite = tree && owner.is_a?(Fond), overwrite
  end

  # Tutti gli oggetti considerati, con il testo di adesso e quello nuovo
  def rows
    @rows ||= objects.group_by { |object| [object.attachable_type, object.attachable_id] }.flat_map do |(type, id), of_record|
      record = records[type][id]
      next [] unless record
      of_record.each_with_index.map do |object, i|
        values = values_for(record, object, i + 1, of_record.size)
        Row.new(:id => object.id, :owner_type => type, :owner_id => id, :file => object.asset_file_name,
                :old_title => object.title, :title => new_text(object.title, @title, values)&.slice(0, TITLE_LIMIT),
                :old_description => object.description, :description => new_text(object.description, @description, values))
      end
    end
  end

  def changes
    @changes ||= rows.select(&:change?)
  end

  # Quanti testi già scritti verrebbero sostituiti
  def overwritten
    changes.count { |row| (row.title? && row.old_title.present?) || (row.description? && row.old_description.present?) }
  end

  def owners_count
    changes.map { |row| [row.owner_type, row.owner_id] }.uniq.size
  end

  def apply!(user)
    DigitalObject.transaction do
      changes.each_slice(500) { |slice| update(slice, user) }
      log
    end
    changes.size
  end

  private

  def objects
    @objects ||= load_objects
  end

  def load_objects
    scope = DigitalObject.where(:attachable_type => @owner.class.name, :attachable_id => @owner.id)
    if @tree
      fond_ids = @owner.subtree.where(:trashed => false, :group_id => @owner.group_id).pluck(:id)
      units    = Unit.where(:fond_id => fond_ids).where.not(:sequence_number => nil)
      scope    = DigitalObject.where(:attachable_type => 'Fond', :attachable_id => fond_ids).
        or(DigitalObject.where(:attachable_type => 'Unit', :attachable_id => units.select(:id)))
    end
    scope.select(:id, :attachable_type, :attachable_id, :position, :title, :description, :asset_file_name, :asset_content_type).
      order(:attachable_type, :attachable_id, :position, :id).to_a
  end

  # { 'Unit' => { id => record }, 'Fond' => {...} }
  def records
    @records ||= Hash.new do |found, type|
      ids   = load_ids[type] || []
      scope = type.constantize.where(:id => ids)
      scope = scope.includes(:fond) if type == 'Unit'
      scope = scope.includes(:preferred_event) if type.constantize.reflect_on_association(:preferred_event)
      found[type] = scope.index_by(&:id)
    end
  end

  def load_ids
    @load_ids ||= objects.group_by(&:attachable_type).transform_values { |found| found.map(&:attachable_id).uniq }
  end

  def values_for(record, object, number, total)
    { 'titolo' => text(record.try(:formatted_title).presence || record.try(:display_name).presence || record.try(:name)).truncate(150, :separator => ' ', :omission => '…'),
      'segnatura' => text(record.try(:reference_number)), 'data' => text(record.try(:preferred_event)&.full_display_date),
      'complesso' => text(record.is_a?(Unit) ? record.fond&.name : nil), 'tipo' => kind(object), 'numero' => number.to_s, 'totale' => total.to_s,
      'file' => File.basename(object.asset_file_name.to_s, '.*') }
  end

  def text(value)
    value.to_s.squish
  end

  def kind(object)
    case object.asset_content_type.to_s
    when /pdf/ then 'documento PDF'
    when /video|mp4/ then 'video'
    else 'immagine'
    end
  end

  # Il testo nuovo, oppure quello di adesso se non va toccato
  def new_text(current, template, values)
    return current if template.empty? || (current.present? && !@overwrite)
    fill(template, values).presence || current
  end

  # Un segnaposto senza valore (una scheda senza segnatura) non lascia virgole o parentesi vuote
  def fill(template, values)
    text = template.gsub(/\{([^{}]+)\}/) { values[$1].presence || "\0" }
    return text unless text.include?("\0")
    starts_empty = text.start_with?("\0")
    text = text.gsub(/\s*[(\[]\0[)\]]/, '').gsub(/\0\s*[,;:.\-–]/, '').gsub(/[,;:\-–]\s*\0/, '').delete("\0").
      gsub(/[ \t]{2,}/, ' ').sub(/\A[\s,;:.\-–]+/, '').strip
    starts_empty ? text.sub(/\A\p{Ll}/, &:upcase) : text
  end

  def update(slice, user)
    connection = DigitalObject.connection
    sets = %w[title description].filter_map do |column|
      changed = slice.select(&:"#{column}?")
      next if changed.empty?
      cases = changed.map { |row| "WHEN #{row.id} THEN #{connection.quote(row[column])}" }.join(' ')
      "#{column} = CASE id #{cases} ELSE #{column} END"
    end
    sets << "updated_by = #{user.id.to_i}" << "updated_at = #{connection.quote(Time.current.to_fs(:db))}"
    DigitalObject.where(:id => slice.map(&:id)).update_all(sets.join(', '))
  end

  # Nella cronologia una voce per scheda, con i testi di prima e quelli nuovi
  def log
    changes.group_by(&:owner_type).each do |type, of_type|
      details = of_type.group_by(&:owner_id).transform_values do |objects|
        { 'digital_object_titles' => pair(objects.select(&:title?), :old_title, :title),
          'digital_object_descriptions' => pair(objects.select(&:description?), :old_description, :description) }.compact
      end
      RecordChange.log_many(type, details.keys, 'update', :details => details, :note => 'Compilati in blocco')
    end
  end

  def pair(objects, before, after)
    return if objects.empty?
    [before, after].map { |field| objects.map(&field).reject(&:blank?).join("\n").truncate(4000).presence }
  end
end
