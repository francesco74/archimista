require 'test_helper'

# Controllo qualità: le sezioni da completare si aprono con pulsanti veri; la pagina
# del soggetto produttore non va più in errore e "modifica" porta alla sua scheda.
class QualityChecksTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    login create_user('autore_a', @group => 'author')
  end

  test "complesso: campi mancanti con pulsante che apre l'elenco" do
    get "/quality_checks/#{@fond.id}/fond"
    assert_response :success
    assert_select 'p.am-qc-warn button.am-qc-toggle[data-bs-toggle=collapse][data-bs-target="#fonds-no-event"][aria-expanded="false"][aria-controls="fonds-no-event"]'
    assert_select '#fonds-no-event.collapse'
    assert_select '[data-toggle], [data-target]', 0
    assert_select 'p.am-qc-ok svg.icon'
    # ogni pulsante è chiuso: dice "Mostra" e non contiene i titoli che seguono
    toggles = css_select('button.am-qc-toggle')
    assert toggles.any?
    toggles.each { |b| assert_select b, '.am-qc-more', 1, b['data-bs-target'] }
    assert_select 'button.am-qc-toggle h4, button.am-qc-toggle .collapse', 0
    assert_select 'button.am-qc-toggle[data-bs-target="#fonds-no-description"]'
  end

  test "soggetto produttore: la pagina si apre e modifica porta alla scheda" do
    creator = Creator.create!(group: @group, creator_type: 'C',
                              preferred_name_attributes: { name: 'Comune di prova', preferred: true, qualifier: 'A' })
    get "/quality_checks/#{creator.id}/creator"
    assert_response :success
    assert_select 'h2.am-qc-title', text: 'Comune di prova'
    assert_select 'a.am-qc-fix[href=?]', "/creators/#{creator.id}/edit"
  end
end
