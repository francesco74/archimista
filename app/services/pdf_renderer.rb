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
class PdfRenderer
  CHROMIUM = ENV.fetch("CHROMIUM_PATH", "/usr/bin/chromium")
  # report molto grandi richiedono tempo (2500 pagine: circa 1 minuto e mezzo)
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

  def self.render(html, path, margin_mm: 10, landscape: false)
    paper_w, paper_h = landscape ? A4_MM.reverse : A4_MM
    printable_px = (paper_w - 2 * margin_mm) * CSS_PX_PER_MM
    layout_px = (printable_px / WK_ZOOM).floor

    browser = Ferrum::Browser.new(
      browser_path: CHROMIUM,
      headless: true,
      timeout: TIMEOUT,
      process_timeout: 30,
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
    page.command("Emulation.setDeviceMetricsOverride",
                 width: layout_px, height: 1000, deviceScaleFactor: 1, mobile: false)
    page.command("Page.setDocumentContent", frameId: page.main_frame.id, html: html)

    content_px = page.command("Page.getLayoutMetrics").dig("cssContentSize", "width").to_f
    scale = WK_ZOOM * (content_px > layout_px ? layout_px / content_px : 1.0)
    page.command("Emulation.clearDeviceMetricsOverride")

    margin_in = margin_mm / MM_PER_INCH
    page.pdf(
      path: path,
      paper_width: (paper_w / MM_PER_INCH).round(3),
      paper_height: (paper_h / MM_PER_INCH).round(3),
      margin_top: margin_in, margin_bottom: margin_in,
      margin_left: margin_in, margin_right: margin_in,
      scale: scale.floor(3).clamp(0.1, 2.0),
      print_background: true,
      timeout: TIMEOUT
    )
    path
  ensure
    browser&.quit
  end
end
