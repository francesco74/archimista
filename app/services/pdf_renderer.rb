# Converte in PDF l'HTML dei report con Chromium headless (sostituisce wkhtmltopdf,
# non più mantenuto). Chromium è il pacchetto Debian dell'immagine; ferrum lo pilota
# tramite il protocollo DevTools.
#
# Sicurezza:
# - Chromium riceve solo l'HTML generato dall'applicazione, impostato direttamente nella
#   pagina (about:blank): nessun file e nessun URL da aprire;
# - JavaScript disattivato;
# - rete chiusa: tutte le richieste passano da un proxy inesistente, quindi un riferimento
#   a una risorsa esterna o della rete interna non viene caricato;
# - un browser nuovo per ogni report, chiuso alla fine.
# Il sandbox di Chromium richiede privilegi che il container non ha (capabilities rimosse):
# per questo gira con --no-sandbox, compensato dalle restrizioni sopra.
require "open3"
require "nokogiri"

class PdfRenderer
  CHROMIUM = ENV.fetch("CHROMIUM_PATH", "/usr/bin/chromium")
  # report molto grandi richiedono tempo (3.000 pagine: circa mezzo minuto, a pezzi)
  TIMEOUT = ENV.fetch("PDF_TIMEOUT_SECONDS", "900").to_i

  MM_PER_INCH = 25.4
  CSS_PX_PER_MM = 96 / MM_PER_INCH
  A4_MM = [210.0, 297.0].freeze

  # html:      documento completo
  # path:      file PDF da scrivere
  # margin_mm: margini della pagina (come wkhtmltopdf: 10 mm)
  #
  # Dimensioni come wkhtmltopdf con "smart shrinking" (misurate sui PDF prodotti finora):
  # la pagina è impaginata su una larghezza pari a 1,25 volte l'area stampabile e stampata
  # a 0,8 della dimensione CSS; un contenuto più largo viene rimpicciolito ancora quanto
  # basta per farlo stare.
  WK_ZOOM = 0.8

  # Documenti grandi: Chromium impagina in un tempo che cresce col quadrato delle pagine
  # (inventario di 11.000 unità: 10 minuti). Oltre SPLIT_MIN_BLOCKS blocchi .pbi_avoid il
  # documento è stampato a pezzi di CHUNK_BLOCKS blocchi (tagliando solo tra un blocco e
  # l'altro) e i PDF sono uniti con qpdf; la scala è calcolata una volta sul documento intero.
  # Ogni pezzo comincia su una pagina nuova. I report più piccoli restano invariati.
  CHUNK_BLOCKS = ENV.fetch("PDF_CHUNK_BLOCKS", "600").to_i
  SPLIT_MIN_BLOCKS = ENV.fetch("PDF_SPLIT_MIN_BLOCKS", "1000").to_i
  QPDF = ENV.fetch("QPDF_PATH", "/usr/bin/qpdf")

  def self.render(html, path, margin_mm: 10, landscape: false)
    paper_w, paper_h = landscape ? A4_MM.reverse : A4_MM
    printable_px = (paper_w - 2 * margin_mm) * CSS_PX_PER_MM
    layout_px = (printable_px / WK_ZOOM).floor

    browser = Ferrum::Browser.new(
      browser_path: CHROMIUM,
      headless: true,
      timeout: TIMEOUT,
      process_timeout: 30,
      # Nessuna connessione: proxy inesistente anche per localhost ("<-loopback>" toglie
      # l'eccezione predefinita di Chromium per gli indirizzi locali)
      proxy: { host: "127.0.0.1", port: 9, bypass: "<-loopback>" },
      browser_options: {
        "no-sandbox" => nil,
        "disable-gpu" => nil,
        "blink-settings" => "scriptEnabled=false"
      }
    )
    page = browser.create_page
    page.command("Emulation.setScriptExecutionDisabled", value: true)
    page.command("Emulation.setEmulatedMedia", media: "print")

    # Larghezza del contenuto impaginato alla larghezza di wkhtmltopdf
    page.command("Emulation.setDeviceMetricsOverride",
                 width: layout_px, height: 1000, deviceScaleFactor: 1, mobile: false)
    set_content(page, html)
    content_px = page.command("Page.getLayoutMetrics").dig("cssContentSize", "width").to_f
    scale = WK_ZOOM * (content_px > layout_px ? layout_px / content_px : 1.0)
    page.command("Emulation.clearDeviceMetricsOverride")

    margin_in = margin_mm / MM_PER_INCH
    pdf_options = {
      paper_width: (paper_w / MM_PER_INCH).round(3),
      paper_height: (paper_h / MM_PER_INCH).round(3),
      margin_top: margin_in, margin_bottom: margin_in,
      margin_left: margin_in, margin_right: margin_in,
      scale: scale.floor(3).clamp(0.1, 2.0),
      print_background: true,
      timeout: TIMEOUT
    }

    chunks = split_html(html)
    if chunks.size <= 1
      page.pdf(path: path, **pdf_options)
    else
      parts = chunks.each_with_index.map do |chunk, i|
        part = "#{path}.part#{i}.pdf"
        set_content(page, chunk)
        page.pdf(path: part, **pdf_options)
        part
      end
      merge_pdfs(parts, path)
    end
    path
  ensure
    browser&.quit
    Array(parts).each { |f| File.delete(f) if File.exist?(f) }
  end

  def self.set_content(page, html)
    page.command("Page.setDocumentContent", frameId: page.main_frame.id, html: html)
  end

  # Pezzi del documento, ciascuno un documento completo (head, body e contenitori) con una
  # parte consecutiva dei blocchi .pbi_avoid "foglia" (senza altri .pbi_avoid dentro).
  # Un solo elemento se il documento è piccolo.
  def self.split_html(html)
    return [html] if CHUNK_BLOCKS <= 0 || html.scan('pbi_avoid').size < SPLIT_MIN_BLOCKS

    doc = Nokogiri::HTML(html)
    leaves = doc.css('.pbi_avoid').reject { |n| n.at_css('.pbi_avoid') }
    return [html] if leaves.size < SPLIT_MIN_BLOCKS

    paths = leaves.map(&:path)
    leaves.each_slice(CHUNK_BLOCKS).with_index.map do |group, i|
      first = i * CHUNK_BLOCKS
      last  = first + group.size - 1
      chunk = doc.dup
      # nodi cercati prima di modificare il documento (i percorsi XPath sono posizionali)
      start_node = first > 0 ? chunk.at_xpath(paths[first - 1]) : nil
      end_node   = last < leaves.size - 1 ? chunk.at_xpath(paths[last]) : nil
      # tutto ciò che precede il blocco iniziale appartiene ai pezzi precedenti...
      cut_before(start_node) if start_node
      # ...e tutto ciò che segue il blocco finale ai pezzi successivi
      cut_after(end_node) if end_node
      chunk.to_html
    end
  end

  # Toglie node (l'ultimo blocco del pezzo precedente) e quanto lo precede nel documento,
  # lasciando gli elementi che lo contengono.
  def self.cut_before(node)
    node.previous_sibling.remove while node.previous_sibling
    current = node.parent
    node.remove
    while current && current.name != "body" && !current.document?
      current.previous_sibling.remove while current.previous_sibling
      current = current.parent
    end
  end

  # Toglie quanto segue node (l'ultimo blocco del pezzo), lasciando i contenitori.
  def self.cut_after(node)
    current = node
    while current && current.name != "body" && !current.document?
      current.next_sibling.remove while current.next_sibling
      current = current.parent
    end
  end

  def self.merge_pdfs(parts, path)
    out, status = Open3.capture2e(QPDF, "--empty", "--pages", *parts, "--", path)
    # 3 = completato con avvisi
    raise "qpdf: unione dei PDF non riuscita: #{out}" unless [0, 3].include?(status.exitstatus)
  end
end
