require 'test_helper'

# Report PDF generati con Chromium headless (app/services/pdf_renderer.rb)
class ReportsTest < ActionDispatch::IntegrationTest
  XHR = { 'X-Requested-With' => 'XMLHttpRequest' }.freeze

  setup do
    skip 'Chromium non installato' unless File.executable?(PdfRenderer::CHROMIUM)
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo per report')
    3.times { |i| create_unit(@fond, "Unità #{i + 1} <b>non grassetto</b>") }
    login create_user('autore_a', @group => 'author')
  end

  %w[summary inventory creators labels units].each do |report|
    test "report #{report} in PDF" do
      get "/reports/#{@fond.id}/#{report}.pdf", headers: XHR
      assert_response :success
      file = JSON.parse(response.body)['file']
      assert_match(/\A#{report}-[\w-]+\.pdf\z/, file)
      get '/reports/download', params: { file: file }
      assert_response :success
      assert response.body.start_with?('%PDF'), 'contenuto PDF'
    ensure
      File.delete(Rails.root.join('public', 'downloads', file)) if file && File.exist?(Rails.root.join('public', 'downloads', file))
    end
  end

  test "download: solo file della cartella dei report" do
    ['../../config/database.yml', '/etc/passwd', '..%2Fconfig%2Fdatabase.yml'].each do |name|
      get '/reports/download', params: { file: name }
      refute_includes response.body, 'adapter', name
      refute_includes response.body, 'root:', name
    end
  end
end
