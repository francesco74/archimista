# Ordine archivistico delle segnature ("Riordina", voce "Segnatura in ordine numerico").
#
# Ogni segnatura è scomposta in livelli, confrontati uno alla volta:
#
#   "b. 5 bis, fasc. 2"    ->  busta 5 bis / fascicolo 2
#   "Gonfaloniere IX, 12"  ->  gonfaloniere 9 / 12
#
# Un livello ha un tipo (busta, registro... le abbreviazioni valgono come la parola intera), un valore
# (numero, numero romano o lettera) e un'aggiunta (bis, ter, a, b...), che resta legata al suo numero:
# tutta la busta 5 viene prima della 5 bis. Se i campi Busta e Fascicolo sono compilati valgono quelli.
#
# Regole per i casi dubbi:
# - al primo livello un numero senza tipo vale come busta, ai successivi come fascicolo; questi vengono
#   per primi, poi gli altri tipi in ordine alfabetico;
# - i, v, x maiuscole sono numeri romani, a meno che nello stesso punto delle altre segnature del
#   complesso ci siano lettere che non lo sono (A, B, E...); C, D, L, M da sole sono lettere, a meno che
#   nello stesso punto ci siano altri numeri romani (II, IV, X...);
# - una lettera dopo un numero ("12 L", "5a") è un'aggiunta, non un numero romano;
# - un'abbreviazione con più significati ("f.") resta un tipo a sé.
#
# Non si scarta nulla: il testo non riconosciuto entra nel confronto in ordine alfabetico.
class ReferenceOrder
  CONTAINERS = {
    'busta'          => %w[b bb busta buste],
    'fascicolo'      => %w[fasc fascc fascicolo fascicoli],
    'sottofascicolo' => %w[sottofasc sottofascicolo sottofascicoli],
    'inserto'        => %w[ins inserto inserti],
    'registro'       => %w[reg regg registro registri],
    'volume'         => %w[vol voll volume volumi],
    'protocollo'     => %w[prot protocollo protocolli],
    'quaderno'       => %w[quad quadd quaderno quaderni],
    'filza'          => %w[filz filza filze],
    'mazzo'          => %w[maz mazzo mazzi],
    'rotolo'         => %w[rot rotolo rotoli],
    'cartella'       => %w[cart cartella cartelle],
    'scatola'        => %w[scat scatola scatole],
    'faldone'        => %w[fald faldone faldoni],
    'pacco'          => %w[pacco pacchi],
    'tavola'         => %w[tav tavv tavola tavole],
    'pergamena'      => %w[perg pergg pergamena pergamene],
    'foglio'         => %w[fol foll foglio fogli],
    'serie'          => %w[ser serie],
    'titolo'         => %w[tit titolo titoli],
    'classe'         => %w[cl classe classi],
    'categoria'      => %w[cat categoria categorie],
    'sezione'        => %w[sez sezione sezioni]
  }.flat_map { |name, forms| forms.map { |form| [form, name] } }.to_h.freeze

  # "busta n. 1" vale "busta 1"
  NUMBER_WORDS = %w[n nn nr num numero numeri].freeze
  ABBREVIATIONS = %w[B N].freeze
  ORDINALS = %w[bis ter quater quinquies sexies septies octies novies decies].freeze

  TOKEN = /(?<number>[0-9]+)|(?<acronym>(?:\p{Lu}\.){2,})|(?<word>\p{Lu}?[\p{Ll}\p{M}]+|\p{Lu}+(?!\p{Ll})|\p{L})/
  ROMAN = /\A(?=.)M{0,3}(CM|CD|D?C{0,3})(XC|XL|L?X{0,3})(IX|IV|V?I{0,3})\z/
  ROMAN_DIGITS = { 'I' => 1, 'V' => 5, 'X' => 10, 'L' => 50, 'C' => 100, 'D' => 500, 'M' => 1000 }.freeze

  NO_VALUE, NUMBER, ROMAN_NUMBER, LETTER = 0, 1, 2, 3

  Token = Struct.new(:kind, :text, :gap)
  Level = Struct.new(:label, :type, :value, :suffix) do
    def self.blank = new('', NO_VALUE, 0, nil)
  end

  # rows: [[id, segnatura, busta, fascicolo], ...] delle unità di un complesso.
  # Restituisce { id => posto }; stesso posto alle segnature equivalenti ("b. 1" e "busta 001"),
  # nil a chi non ha né segnatura né busta né fascicolo.
  def self.ranks(rows)
    new(rows).ranks
  end

  def initialize(rows)
    @rows = rows.map { |id, reference, folder, file| [id, tokenize(reference), folder, file] }
    @seen = Hash.new { |hash, slot| hash[slot] = [] }
    # primo passaggio: si raccolgono i possibili numeri romani e le lettere di ogni punto
    @rows.sort_by { |row| row[1].map(&:text) }.each { |row| parse(row[1]) }
    @seen.default = nil
  end

  def ranks
    keys  = @rows.to_h { |id, tokens, folder, file| [id, key(tokens, folder, file)] }
    order = keys.values.compact.uniq.sort.each_with_index.to_h
    keys.transform_values { |key| order[key] }
  end

  # { id => [[[livello, tipo], numero], ...] }: i numeri arabi di ogni segnatura; senza tipo
  # valgono come busta e poi come fascicolo
  def numbers
    @rows.to_h do |id, tokens, folder, file|
      levels = parse(tokens)
      levels = with_fields(levels, folder, file) if folder || file
      [id, levels.each_with_index.select { |level, _| level.type == NUMBER }.map do |level, i|
        [[i, level.label.presence || (i.zero? ? 'busta' : 'fascicolo')], level.value]
      end]
    end
  end

  private

  def tokenize(reference)
    # "n°", "nº"
    text   = reference.to_s.unicode_normalize(:nfc).gsub(/[°ºª]/, ' ')
    text   = text.gsub(/(?<=[IVXLCDM])(?=(?:#{ORDINALS.join('|')})\b)/, ' ') # "IXbis"
    tokens = []
    finish = 0
    while (match = TOKEN.match(text, finish))
      gap  = text[finish...match.begin(0)]
      kind = %i[number acronym word].find { |name| match[name] }
      # "C.D." è una sigla; "I.V." sono due livelli
      if kind == :acronym && match[0].delete('.').chars.count { |c| !'IVX'.include?(c) } < 2
        tokens << Token.new(:word, match[0][0], gap)
        finish = match.begin(0) + 1
      else
        tokens << Token.new(kind, match[0].delete('.'), gap)
        finish = match.end(0)
      end
    end
    tokens
  end

  def key(tokens, folder, file)
    levels = parse(tokens)
    return if levels.empty? && folder.nil? && file.nil?

    levels = with_fields(levels, folder, file) if folder || file
    levels.each_with_index.map { |level, index| level_key(level, index) }
  end

  # i campi Busta e Fascicolo prevalgono sulla segnatura, che continua a dire il resto
  # ("5 bis", "registro 2 della busta 1", numeri oltre il fascicolo)
  def with_fields(levels, folder, file)
    if folder
      same   = levels[0] && levels[0].type == NUMBER && levels[0].value == folder && ['', 'busta'].include?(levels[0].label)
      levels = [Level.blank, Level.blank] + levels if !same && levels.any?
      levels[0] = Level.new('busta', NUMBER, folder, same ? levels[0].suffix : nil)
    end
    if file
      levels[0] ||= Level.blank
      same = levels[1] && levels[1].type == NUMBER && levels[1].value == file
      levels[1] = Level.new(same ? levels[1].label : 'fascicolo', NUMBER, file, same ? levels[1].suffix : nil)
    end
    levels
  end

  def level_key(level, index)
    usual = level.label.empty? || level.label == (index.zero? ? 'busta' : 'fascicolo')
    # senza un tipo che li accomuni, romani e arabi sono due serie diverse: "VIII 1" non va tra "8" e "9"
    type  = level.type == ROMAN_NUMBER && !level.label.empty? ? NUMBER : level.type
    letter = type == LETTER
    [usual ? 0 : 1, usual ? '' : level.label, type, letter ? 0 : level.value, letter ? level.value : '', *suffix_key(level.suffix)]
  end

  def suffix_key(suffix)
    return [0, 0, ''] if suffix.nil?
    ordinal = ORDINALS.index(suffix)
    ordinal ? [1, ordinal, ''] : [2, 0, suffix]
  end

  def parse(tokens)
    levels = []
    words  = []
    close  = lambda do |type, value|
      levels << Level.new(words.join(' '), type, value, nil)
      words = []
    end

    tokens.each_with_index do |token, index|
      if token.kind == :number
        close.call(NUMBER, token.text.to_i)
        next
      end

      following = tokens[index + 1]
      word      = plain(token.text)
      after_value = words.empty? && levels.any? && levels.last.type != NO_VALUE && levels.last.suffix.nil?
      if after_value && suffix?(token, word, following, levels.last)
        levels.last.suffix = word
      elsif token.kind == :word && token.text.match?(/\A\p{Lu}+\z/) && (value = symbol(token.text, [levels.size, words.join(' ')]))
        close.call(*value)
      elsif NUMBER_WORDS.include?(word) && following
        next
      elsif words.empty? && lone_letter?(token, following) && after_value
        close.call(LETTER, word)
      else
        words << CONTAINERS.fetch(word, word)
      end
    end
    levels << Level.new(words.join(' '), NO_VALUE, 0, nil) if words.any?
    levels
  end

  # "5 bis", "5/bis", "12 L", "5a": aggiunte al numero che precede
  def suffix?(token, word, following, level)
    return false if token.kind != :word
    return true if ORDINALS.include?(word)
    return false if level.type != NUMBER || token.gap.match?(/[^\s(]/)
    return word.length == 1 || !CONTAINERS.key?(word) if token.gap.empty?
    return false if word.length > 1
    # "5 f. 2": la f è il tipo del livello successivo
    token.text.match?(/\p{Lu}/) || following.nil? || following.kind != :number
  end

  # "1/a"
  def lone_letter?(token, following)
    token.text.length == 1 && (following.nil? || following.kind != :number)
  end

  # Valore di una parola maiuscola: numero romano, lettera, oppure nil se è una parola (ECA, CD).
  # slot è il punto della segnatura: livello e parole che precedono.
  def symbol(text, slot)
    @seen[slot] |= [text] if @seen.default_proc
    return [ROMAN_NUMBER, roman_value(text)] if roman?(text, slot)
    return if text.length > 1
    # "B. 12" è una busta e "N. 12" un numero, se nello stesso punto non ci sono altre lettere
    return if ABBREVIATIONS.include?(text) &&
              (@seen[slot] || []).none? { |other| other.length == 1 && !ABBREVIATIONS.include?(other) && !roman?(other, slot) }
    [LETTER, text.downcase]
  end

  def roman?(text, slot)
    return false unless text.match?(ROMAN)
    seen    = @seen[slot] || []
    letters = seen.any? { |other| other.length == 1 && !ABBREVIATIONS.include?(other) && !other.match?(ROMAN) }
    return false if letters && text.length == 1
    text.match?(/[IVX]/) || (!letters && seen.any? { |other| other.match?(/[IVX]/) && other.match?(ROMAN) })
  end

  def roman_value(text)
    digits = text.chars.map { |char| ROMAN_DIGITS[char] }
    digits.each_with_index.sum { |digit, index| digit < digits[index + 1].to_i ? -digit : digit }
  end

  def plain(text)
    text.unicode_normalize(:nfd).gsub(/\p{M}/, '').downcase
  end
end
