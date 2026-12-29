# Controllo dei dati delle unità di un complesso e dei suoi livelli inferiori: segnature ripetute,
# fuori scala o mancanti, titoli e date. Segnala soltanto, non corregge: un'anomalia può essere voluta.
class UnitQualityCheck
  # rows: [{ :unit => Unit, :detail => "..." }], al massimo MAX_ROWS; count: quante sono in tutto
  Check = Struct.new(:key, :count, :rows)
  Row = Struct.new(:id, :fond_id, :ancestry, :reference, :folder, :file)

  MAX_ROWS = 200
  # un numero è fuori scala se è almeno 5 volte il precedente, quando ci sono abbastanza numeri
  # per dirlo e quelli oltre il salto sono pochi (20116 tra 200 e 202, non gli anni accanto ai numeri)
  JUMP = 5
  MIN_NUMBERS = 5
  MAX_OUTLIERS = 0.1
  # "manca la segnatura" solo dove la maggior parte delle altre unità dello stesso livello ce l'ha
  MOSTLY = 0.5
  OLDEST_YEAR = 500

  UNTITLED = '\A[\[("«\s]*(senza titolo|s\.? ?t\.?|titolo non compilato)[\])"»\s.]*\z'.freeze

  def initialize(fond)
    @fond = fond
    @fond_ids = Fond.subtree_of(fond.id).active.pluck(:id)
  end

  def total
    @total ||= units.count
  end

  def checks
    @checks ||= [
      check(:duplicate_references, duplicate_references),
      check(:outlier_references, outlier_references),
      check(:missing_references, missing_references),
      check(:untitled, untitled),
      check(:inverted_dates, dates("unit_events.start_date_from > unit_events.end_date_to")),
      check(:improbable_dates, dates("unit_events.start_date_from > CURDATE() OR unit_events.end_date_from > CURDATE() OR YEAR(unit_events.start_date_to) < #{OLDEST_YEAR}")),
      check(:suspect_dates, SuspectDates.new(units).found),
      check(:dates_outside_fond, dates_outside_fond),
      check(:no_dates, units.where("NOT EXISTS (SELECT 1 FROM unit_events e WHERE e.unit_id = units.id)").order(:sequence_number).pluck(:id).to_h { |id| [id, nil] })
    ]
  end

  private

  # le unità nel cestino non hanno numero
  def units
    Unit.where(:fond_id => @fond_ids).where.not(:sequence_number => nil)
  end

  # found: { id => spiegazione }, nell'ordine in cui mostrarle
  def check(key, found)
    shown = found.first(MAX_ROWS)
    records = Unit.where(:id => shown.map(&:first)).includes(:preferred_event, :fond).index_by(&:id)
    Check.new(key, found.size, shown.map { |id, detail| { :unit => records[id], :detail => detail } })
  end

  def rows_by_fond
    @rows_by_fond ||= units.order(:sequence_number).
      pluck(:id, :fond_id, :ancestry, :reference_number, :folder_number, :file_number).
      map { |values| Row.new(*values) }.group_by(&:fond_id)
  end

  def references(rows)
    ReferenceOrder.new(rows.map { |row| [row.id, row.reference, row.folder, row.file] })
  end

  # stessa segnatura, anche se scritta in modo diverso ("b. 1" e "busta 001"), nello stesso livello
  def duplicate_references
    rows_by_fond.each_with_object({}) do |(_, rows), found|
      ranks = references(rows).ranks
      rows.select { |row| ranks[row.id] }.group_by { |row| [row.ancestry, ranks[row.id]] }.each_value do |same|
        same.each { |row| found[row.id] = "#{same.size} unità con la stessa segnatura" } if same.size > 1
      end
    end
  end

  def outlier_references
    rows_by_fond.each_with_object({}) do |(_, rows), found|
      numbers = references(rows).numbers.flat_map { |id, values| values.map { |slot, number| [slot, number, id] } }
      numbers.group_by(&:first).each_value do |group|
        limit = scale_limit(group.map { |_, number, _| number })
        next unless limit
        group.each { |_, number, id| found[id] = "#{number}: gli altri numeri arrivano a #{limit}" if number > limit }
      end
    end
  end

  # l'ultimo numero prima del salto, nil se non ci sono numeri fuori scala
  def scale_limit(numbers)
    distinct = numbers.uniq.sort
    return if distinct.size < MIN_NUMBERS
    from = distinct.size / 2
    limit = distinct[from..].each_cons(2).find { |a, b| a.positive? && b >= a * JUMP }&.first
    limit if limit && numbers.count { |number| number > limit } <= [numbers.size * MAX_OUTLIERS, 1].max
  end

  def missing_references
    rows_by_fond.each_with_object({}) do |(_, rows), found|
      rows.group_by { |row| row.ancestry.to_s.count("/") + (row.ancestry.present? ? 1 : 0) }.each_value do |level|
        missing = level.select { |row| row.reference.blank? && row.folder.nil? && row.file.nil? }
        next if missing.empty? || missing.size > level.size * MOSTLY || missing.size == level.size
        missing.each { |row| found[row.id] = "#{level.size - missing.size} su #{level.size} hanno la segnatura" }
      end
    end
  end

  def untitled
    units.where("units.title IS NULL OR TRIM(units.title) = '' OR REGEXP_LIKE(units.title, ?, 'i')", UNTITLED).
      order(:sequence_number).pluck(:id, :title).to_h { |id, title| [id, title.blank? ? "titolo vuoto" : nil] }
  end

  def dates(condition)
    units.joins("INNER JOIN unit_events ON unit_events.unit_id = units.id").where(condition).
      order(:sequence_number).pluck(:id).uniq.to_h { |id| [id, nil] }
  end

  # Solo quando è certo: "1930" non è fuori da "1930 giugno 12 - 1945"
  def dates_outside_fond
    units.joins("INNER JOIN unit_events ON unit_events.unit_id = units.id AND unit_events.preferred = 1
                 INNER JOIN fond_events ON fond_events.fond_id = units.fond_id AND fond_events.preferred = 1").
      where("unit_events.start_date_to < fond_events.start_date_from OR unit_events.end_date_from > fond_events.end_date_to").
      order(:sequence_number).pluck(:id, Arel.sql("YEAR(fond_events.start_date_from)"), Arel.sql("YEAR(fond_events.end_date_to)")).
      to_h { |id, from, to| [id, "estremi del complesso: #{from} - #{to}"] }
  end
end
