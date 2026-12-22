# Testi delle schede (Textile) negli export EAD3 (EAD e ICAR-Import).
#
# Prima il testo finiva nell'XML così com'era, con i simboli Textile (_corsivo_, *grassetto*,
# elenchi "* " e "# "). Qui diventa EAD3: paragrafi <p> con <lb/> per gli a capo,
# <emph render="italic|bold">, <ref href> per i collegamenti, <list>/<item> per gli elenchi.
# Le regole sono quelle dell'editor visuale (public/javascripts/textile-editor.js): quello che
# l'editor mostra formattato è esportato formattato, il resto resta testo.
# Il dato nel database e nell'export AEF non cambia: resta Textile.
require "builder"

module TextileEad
  LINK   = /"([^"\n]+)":(https?:\/\/[^\s"<>]+?)(?=[.,;:!?)\]]*(?:\s|\z))/
  BOLD   = /(\A|[\s(\["'])\*(?=\S)([^*\n]*?\S)\*(?=\z|[\s.,;:!?)\]"'])/
  ITALIC = /(\A|[\s(\["'])_(?=\S)([^_\n]*?\S)_(?=\z|[\s.,;:!?)\]"'])/
  PATTERNS = [[LINK, :link], [BOLD, :bold], [ITALIC, :italic]].freeze
  LIST_LINE = /\A([*#]) (.*)\z/

  module_function

  # Segmenti di una riga: stringhe e [:bold|:italic, segmenti] o [:link, url, testo].
  def inline(text, active = [])
    segs = []
    text = text.to_s
    until text.empty?
      best = nil
      PATTERNS.each do |re, kind|
        next if active.include?(kind)
        m = re.match(text)
        next unless m
        start = kind == :link ? m.begin(0) : m.begin(0) + m[1].length
        best = [m, kind, start] if best.nil? || start < best[2]
      end
      unless best
        segs << text
        break
      end
      m, kind, start = best
      segs << text[0...start] if start > 0
      segs << (kind == :link ? [:link, m[2], m[1]] : [kind, inline(m[2], active + [kind])])
      text = text[m.end(0)..]
    end
    segs
  end

  # Blocchi: [:p, [righe]] (righe = segmenti) e [:list, :ordered|:unordered, [voci]].
  def blocks(text)
    result = []
    text.to_s.gsub(/\r\n?/, "\n").split("\n").each do |line|
      if (m = LIST_LINE.match(line))
        type = m[1] == '#' ? :ordered : :unordered
        last = result.last
        if last && last[0] == :list && last[1] == type
          last[2] << inline(m[2])
        else
          result << [:list, type, [inline(m[2])]]
        end
      elsif line.strip.empty?
        result << [:break]
      else
        last = result.last
        if last && last[0] == :p
          last[1] << inline(line)
        else
          result << [:p, [inline(line)]]
        end
      end
    end
    result.reject { |b| b[0] == :break }
  end

  # Contenuto di un elemento che ammette paragrafi ed elenchi (scopecontent, custodhist...).
  # L'XML del campo è costruito senza indentazione e inserito già pronto: con l'indentazione
  # di Rails (indent: 2) il testo misto a <emph> riceverebbe a capo e spazi in più.
  def write(xml, text)
    xml << to_ead(text)
  end

  def to_ead(text)
    out = ::Builder::XmlMarkup.new
    bl = blocks(text)
    return out.tag!('p', '') if bl.empty?
    bl.each do |b|
      if b[0] == :p
        out.tag!('p') do
          b[1].each_with_index do |segs, i|
            out.tag!('lb') if i > 0
            write_segments(out, segs)
          end
        end
      else
        attrs = b[1] == :ordered ? { :listtype => 'ordered', :numeration => 'arabic' } : { :listtype => 'unordered' }
        out.tag!('list', attrs) do
          b[2].each { |segs| out.tag!('item') { write_segments(out, segs) } }
        end
      end
    end
    out.target!
  end

  def write_segments(xml, segs)
    segs.each do |s|
      if s.is_a?(String)
        xml.text!(s)
      elsif s[0] == :link
        xml.tag!('ref', { :href => s[1] }, s[2])
      else
        xml.tag!('emph', { :render => s[0].to_s }) { write_segments(xml, s[1]) }
      end
    end
  end

  # Import: da elementi EAD3 (scopecontent, custodhist... o i loro <p>) di nuovo a Textile.
  # Un <p> senza elementi interni (file prodotti prima di questa versione, o da altri sistemi)
  # dà il testo come prima. squish: true per gli import che normalizzavano gli spazi.
  def textile(nodes, squish: false)
    blocks = []
    (nodes.is_a?(Nokogiri::XML::Node) ? [nodes] : nodes.to_a).each do |node|
      if node.name == 'p'
        blocks << inline_textile(node, squish)
      else
        node.element_children.each do |el|
          case el.name
          when 'p' then blocks << inline_textile(el, squish)
          when 'list'
            mark = (el['listtype'] == 'ordered' || el['type'] == 'ordered') ? '# ' : '* '
            items = el.element_children.select { |i| i.name == 'item' }
            blocks << items.map { |i| mark + inline_textile(i, squish) }.join("\n")
          end
        end
      end
    end
    blocks.reject(&:empty?).join("\n\n")
  end

  def inline_textile(el, squish)
    return (squish ? el.text.squish : el.text) if el.element_children.empty?
    el.children.map do |c|
      if c.text?
        squish ? c.text.gsub(/\s+/, ' ') : c.text
      elsif c.element?
        case c.name
        when 'lb' then "\n"
        when 'emph'
          inner = inline_textile(c, squish)
          case c['render']
          when 'italic' then "_#{inner}_"
          when 'bold' then "*#{inner}*"
          else inner
          end
        when 'ref' then c['href'].present? ? "\"#{c.text}\":#{c['href']}" : c.text
        else inline_textile(c, squish)
        end
      else
        ''
      end
    end.join.then { |t| squish ? t.gsub(/ *\n */, "\n").strip : t }
  end

  # Testo senza simboli, per gli elementi che ammettono solo testo (physdesc, part).
  def plain(text)
    return text if text.nil?
    text.to_s.gsub(/\r\n?/, "\n").split("\n").map do |line|
      m = LIST_LINE.match(line)
      plain_segments(inline(m ? m[2] : line))
    end.join("\n")
  end

  def plain_segments(segs)
    segs.map do |s|
      if s.is_a?(String) then s
      elsif s[0] == :link then "#{s[2]} (#{s[1]})"
      else plain_segments(s[1])
      end
    end.join
  end
end
