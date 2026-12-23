require 'test_helper'

# Pagine dei report: riquadri nella pagina del complesso, comandi raggiungibili da tastiera,
# casella "Includi i livelli discendenti" con la sua etichetta.
class ReportsPagesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo per report')
    create_unit(@fond, 'Unità 1')
    login create_user('autore_a', @group => 'author')
  end

  test "pagina del complesso: un riquadro per report, quelli senza dati non cliccabili" do
    get "/reports/#{@fond.id}/dashboard"
    assert_response :success
    assert_select '.am-report-card h3 a[href=?]', "/reports/#{@fond.id}/inventory", text: 'Inventario'
    assert_select '.am-report-card h3 a', text: 'Lista unità'
    assert_select '.am-report-card .am-report-count', text: '1 unità'
    # nessun soggetto produttore collegato
    assert_select '.am-report-card-off h3 span', text: 'Lista soggetti produttori'
  end

  test "inventario: impostazioni raggiungibili da tastiera, pulsanti che non inviano il modulo" do
    get "/reports/#{@fond.id}/inventory"
    assert_response :success
    assert_select '#index-controls a.pdf.btn-primary', text: /Genera PDF/
    assert_select '#select-report-columns[type=button]:not([tabindex])'
    assert_select '#report-settings-dialog[aria-labelledby="report-settings-title"]'
    assert_select 'form#report-settings-form'
    assert_select '.list-area-cmd-btn:not([type=button])', 0
    assert_select '.list-area-cmd-btn[tabindex]', 0
  end

  test "lista unità: casella dei livelli discendenti con etichetta" do
    get "/reports/#{@fond.id}/units", params: { mode: 'preview', subtree: '1', order: 'sequence_number' }
    assert_response :success
    assert_select '#unit-path-wrapper input#include-subtree[checked]'
    assert_select 'label[for="include-subtree"]', text: 'Includi i livelli discendenti'
    assert_select '#unit-path-tree.am-tree'
  end
end
