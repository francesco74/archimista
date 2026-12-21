module SearchHelper
  SNIPPET_CONTEXT = 90

  # Estratto attorno alla prima occorrenza, con i termini evidenziati (testo sempre escapato)
  def search_snippet(text, matcher)
    text = text.to_s.squish
    first = matcher && text =~ matcher
    return h(text.truncate(2 * SNIPPET_CONTEXT)) unless first
    from = [first - SNIPPET_CONTEXT, 0].max
    to = [first + SNIPPET_CONTEXT * 2, text.length].min
    piece = text[from...to]
    html = search_highlight(piece, matcher).to_str
    html = "&hellip; #{html}" if from > 0
    html = "#{html} &hellip;" if to < text.length
    html.html_safe
  end

  # testo escapato con i termini evidenziati
  def search_highlight(text, matcher)
    text = text.to_s
    return h(text) unless matcher
    out = +""
    last = 0
    text.scan(matcher) do
      m = Regexp.last_match
      out << h(text[last...m.begin(0)]) << "<mark>" << h(m[0]) << "</mark>"
      last = m.end(0)
    end
    out << h(text[last..])
    out.html_safe
  end

  def search_link(scope, extra = {})
    search_path(request.query_parameters.merge("scope" => scope, "page" => nil).merge(extra.stringify_keys).compact)
  end
end
