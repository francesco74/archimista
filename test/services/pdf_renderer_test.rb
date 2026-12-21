require 'test_helper'

# Divisione dei report molto grandi in pezzi stampati separatamente (PdfRenderer.split_html)
class PdfRendererTest < ActiveSupport::TestCase
  def report(fonds, units_per_fond)
    body = (1..fonds).map do |f|
      units = (1..units_per_fond).map { |u| %(<div class="pbi_avoid"><p>U#{f}-#{u}</p></div>) }.join
      %(<div class="pbi_avoid"><h2>Fondo #{f}</h2>#{units}<p>Fine #{f}</p></div>)
    end.join
    %(<!DOCTYPE html><html><head><style>p{margin:0}</style></head><body><h1>Inventario</h1>#{body}<p>Chiusura</p></body></html>)
  end

  def texts(html)
    Nokogiri::HTML(html).css('p, h1, h2').map(&:text)
  end

  test "un report piccolo non viene diviso" do
    html = report(2, 100)
    assert_equal [html], PdfRenderer.split_html(html)
  end

  test "un report grande è diviso tra un blocco e l'altro senza perdere né duplicare testo" do
    html = report(3, 500) # 1500 blocchi foglia
    chunks = PdfRenderer.split_html(html)
    assert_equal (1500.0 / PdfRenderer::CHUNK_BLOCKS).ceil, chunks.size
    assert_equal texts(html), chunks.flat_map { |c| texts(c) }, 'stesso testo, stesso ordine'
    chunks.each do |c|
      doc = Nokogiri::HTML(c)
      assert doc.at_css('head style'), 'ogni pezzo ha lo stile del documento'
      assert doc.css('.pbi_avoid .pbi_avoid').size <= PdfRenderer::CHUNK_BLOCKS
    end
    assert_includes texts(chunks.first), 'Inventario'
    assert_includes texts(chunks.last), 'Chiusura'
  end

  test "report grande in PDF: un unico file con tutte le pagine" do
    skip 'Chromium non installato' unless File.executable?(PdfRenderer::CHROMIUM)
    skip 'qpdf non installato' unless File.executable?(PdfRenderer::QPDF)
    path = Rails.root.join('tmp', "split-test-#{Process.pid}.pdf").to_s
    PdfRenderer.render(report(2, 700), path)
    out, = Open3.capture2(PdfRenderer::QPDF, '--show-npages', path)
    assert_operator out.to_i, :>, 1
  ensure
    File.delete(path) if path && File.exist?(path)
  end
end
