# Date probabilmente sbagliate: anni che non tornano con le unità accanto o con l'anno scritto nel titolo
# o nel contenuto (1035 in mezzo al 1935). È un'ipotesi da verificare: qui non si corregge nulla.
class SuspectDates
  # from1..from2: anni possibili della data iniziale; to1..to2: della data finale
  Row = Struct.new(:id, :fond_id, :reference, :title, :content, :from1, :from2, :to1, :to2)

  NEIGHBOURS = 5          # unità da guardare prima e dopo
  MIN_NEIGHBOURS = 4
  COMPACT = 30            # le vicine dicono qualcosa solo se sono quasi tutte dello stesso periodo
  FAR = 50                # anni di distanza dalle vicine
  FAR_LONG = 100          # per un'unità che comprende anche il loro periodo (1798-1875 in mezzo al 1810)
  VERY_FAR = 150          # sospetta anche dove le unità non sono in ordine cronologico
  MAX_SHARE = 0.01        # se le date lontane sono di più (e più di MAX_FEW) la serie non è in ordine cronologico
  MAX_FEW = 3
  MARGIN = 10             # la correzione proposta cade nel periodo delle vicine, con questo margine

  # un anno isolato: non "1.926", "1926,50" o "n. 1926"
  YEAR = /(?<![\d.,\/])(?<!n\. )(?<!n\.)(1\d{3}|20\d{2})(?!\d|[.,]\d)/
  # qui l'anno del titolo è quello di nascita: "Lista di leva 1913", compilata nel 1931
  BIRTH_YEAR = /\b(leva|nat[oi]|class[ei])\b/i

  # units: unità da controllare, già limitate al complesso e senza il cestino
  def initialize(units)
    @units = units
  end

  # { id => spiegazione }, nell'ordine delle unità
  def found
    @found ||= begin
      far = far_from_neighbours
      rows.each_with_object({}) do |row, found|
        reasons = [title_reason(row), far[row]].compact
        found[row.id] ||= reasons.join("; ") if reasons.any?
      end
    end
  end

  private

  def rows
    @rows ||= @units.
      joins("INNER JOIN unit_events ON unit_events.unit_id = units.id AND unit_events.preferred = 1").
      where.not(:unit_events => { :start_date_from => nil }).
      order(:sequence_number, :id).
      pluck(:id, :fond_id, :reference_number, :title, :content,
            *%w[start_date_from start_date_to end_date_from end_date_to].map { |c| Arel.sql("YEAR(unit_events.#{c})") }).
      map { |values| Row.new(*values) }.
      each { |row| row.from2 ||= row.from1; row.to1 ||= row.from1; row.to2 ||= [row.to1, row.from2].max }
  end

  def years(text)
    text.to_s.scan(YEAR).flatten.map(&:to_i).uniq
  end

  # L'unico anno del titolo differisce per una sola cifra o per due cifre scambiate. Un anno di differenza
  # è normale: il consuntivo del 1926 si chiude nel 1927.
  def title_reason(row)
    return if row.from1 != row.to2 || row.title.to_s.match?(BIRTH_YEAR)
    year, other = years(row.title)
    "nel titolo c'è #{year}" if year && !other && (year - row.from1).abs > 1 && typo?(row.from1, year)
  end

  # { row => spiegazione }
  def far_from_neighbours
    rows.group_by(&:fond_id).each_value.with_object({}) do |series, found|
      # poche unità: si guardano le altre del complesso controllato
      pool = series.size > MIN_NEIGHBOURS ? series : rows
      positions = pool.each_with_index.to_h { |row, i| [row.id, i] }
      far = series.filter_map do |row|
        period = neighbours_period(pool, positions[row.id]) or next
        distance = distance(row, period)
        long = row.from1 <= period.last && row.to2 >= period.first
        next if distance < (long ? FAR_LONG : FAR) || years(row.title).include?(far_year(row, period))
        [row, period, distance]
      end
      chronological = far.size <= [series.size * MAX_SHARE, MAX_FEW].max
      far.each do |row, period, distance|
        found[row] = explain(row, period) if distance >= VERY_FAR || (chronological && pool.equal?(series))
      end
    end
  end

  # il periodo della metà centrale delle vicine: un altro errore lì accanto non lo sposta
  def neighbours_period(pool, index)
    near = pool[[index - NEIGHBOURS, 0].max...index] + pool[index + 1, NEIGHBOURS]
    return if near.size < MIN_NEIGHBOURS
    years = near.flat_map { |row| [row.from1, row.to2] }.sort
    first, last = years[years.size / 4], years[years.size * 3 / 4]
    first..last if last - first <= COMPACT
  end

  # quanto è lontana la più lontana tra data iniziale e finale
  def distance(row, period)
    [[row.from1, row.from2], [row.to1, row.to2]].map { |a, b| [period.first - b, a - period.last, 0].max }.max
  end

  # l'anno, iniziale o finale, più lontano dalle vicine
  def far_year(row, period)
    [row.from1, row.to2].max_by { |year| [period.first - year, year - period.last].max }
  end

  def explain(row, period)
    year = far_year(row, period)
    text = "le unità vicine sono #{period.first == period.last ? "del #{period.first}" : "tra il #{period.first} e il #{period.last}"}"
    text += "; #{year} è anche un numero della segnatura" if row.reference.to_s.scan(/\d+/).include?(year.to_s)
    return text if title_reason(row)
    near = ((period.first - MARGIN)..(period.last + MARGIN)).to_a
    titled = near & years(row.title)
    return "#{text}; nel titolo c'è #{titled.first}" if titled.size == 1
    likely = near.select { |y| typo?(year, y) }
    # l'anno scritto nel contenuto conta solo qui: da solo è spesso quello di una legge o di un fatto citato
    written = likely & years(row.content)
    return "#{text}; nel contenuto c'è #{written.first}" if written.size == 1
    likely.size == 1 ? "#{text}; forse #{likely.first}" : text
  end

  # una cifra sbagliata o due cifre vicine scambiate
  def typo?(a, b)
    x, y = [a, b].map { |n| n.to_s.rjust(4, "0").chars }
    different = (0..3).reject { |i| x[i] == y[i] }
    different.size == 1 || (different.size == 2 && different[1] == different[0] + 1 && x.values_at(*different) == y.values_at(*different).reverse)
  end
end
