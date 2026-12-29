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

  def unit(title, attributes = {})
    Unit.create!({ title: title, fond_id: @fond.id, root_fond_id: @fond.id, sequence_number: Unit.count + 1 }.merge(attributes))
  end

  def date(unit, from, to = from)
    event = UnitEvent.new(unit_id: unit.id, preferred: true, start_date_from: from[0], start_date_to: from[1], end_date_from: to[0], end_date_to: to[1])
    event.save!(validate: false)
  end

  def year(number) = ["#{number}-01-01", "#{number}-12-31"]

  def reported(key)
    css_select("#units-#{key} tbody tr td:nth-child(2)").map { |td| td.text.strip }.sort
  end

  test "unità: segnature ripetute, fuori scala, mancanti" do
    (1..12).each { |n| unit("u#{n}", reference_number: "b. #{n}") }
    unit('doppia', reference_number: 'busta 003')
    unit('refuso', reference_number: '20116')
    unit('vuota')
    parent = Unit.find_by(title: 'u1')
    unit('figlia', reference_number: 'b. 2', parent: parent)          # altro livello: non è ripetuta
    unit('cestino', reference_number: 'b. 4').update_columns(sequence_number: nil)

    get "/quality_checks/#{@fond.id}/units"
    assert_response :success
    assert_equal %w[doppia u3], reported('duplicate-references')
    assert_equal %w[refuso], reported('outlier-references')
    assert_equal %w[vuota], reported('missing-references')
    assert_select '#units-outlier-references td', text: /20116: gli altri numeri arrivano a 12/
    assert_select '#units-outlier-references a[href=?]', "/units/#{Unit.find_by(title: 'refuso').id}/edit", text: 'modifica'
  end

  test "unità: titoli e date" do
    FondEvent.new(fond_id: @fond.id, preferred: true, start_date_from: '1930-06-12', start_date_to: '1930-06-12',
                  end_date_from: '1950-01-01', end_date_to: '1950-12-31').save!(validate: false)
    date(unit('regolare'), year(1930), year(1950))
    date(unit('(Senza Titolo)'), year(1940))
    date(unit('Senza titolo di proprietà'), year(1940))
    date(unit('invertita'), year(1945), year(1940))
    date(unit('futura'), year(Date.current.year + 2))
    date(unit('antica'), year(1810))
    unit('senza data')

    get "/quality_checks/#{@fond.id}/units"
    assert_equal ['(Senza Titolo)'], reported('untitled')
    assert_equal %w[invertita], reported('inverted-dates')
    assert_equal %w[futura], reported('improbable-dates')
    assert_equal %w[antica futura], reported('dates-outside-fond')
    assert_equal ['senza data'], reported('no-dates')
  end

  test "unità: date probabilmente sbagliate" do
    (1..12).each { |n| date(unit("u#{n}"), year(1925 + n)) }
    date(unit('refuso', content: '10 dicembre 1935'), year(1035))
    date(unit('Nascite. Anno 1930', reference_number: '1414'), year(1414))
    date(unit('estremi'), year(1036), year(1936))
    (13..20).each { |n| date(unit("u#{n}"), year(1925 + n)) }
    date(unit('Consuntivo 1943'), year(1934))                       # titolo: due cifre scambiate
    # non sono segnalate
    date(unit('Consuntivo 1944'), year(1945))                       # un anno di differenza
    date(unit('Lista di leva 1925'), year(1945))                    # anno di nascita
    date(unit('Carte dal 1845'), year(1845))                        # il titolo conferma la data
    date(unit('citazione', content: 'legge del 3 ottobre 1941'), year(1945))
    date(unit('Refuso nel cestino 1945'), year(1045)).then { Unit.find_by(title: 'Refuso nel cestino 1945').update_columns(sequence_number: nil) }

    get "/quality_checks/#{@fond.id}/units"
    assert_response :success
    assert_equal ['Consuntivo 1943', 'Nascite. Anno 1930', 'estremi', 'refuso'], reported('suspect-dates')
    details = css_select('#units-suspect-dates tbody tr').to_h { |tr| [tr.css('td')[1].text.strip, tr.css('td')[4].text] }
    assert_match(/unità vicine sono tra il \d+ e il \d+; nel contenuto c'è 1935/, details['refuso'])
    assert_match(/1414 è anche un numero della segnatura; nel titolo c'è 1930/, details['Nascite. Anno 1930'])
    assert_match(/forse 1936/, details['estremi'])
    assert_match(/nel titolo c'è 1943/, details['Consuntivo 1943'])
  end

  test "unità: in una raccolta senza ordine cronologico le date lontane non sono segnalate" do
    # una lettera del 1870 ogni otto, il resto del 1930; il 1530 resta sospetto
    40.times { |n| date(unit("r#{n}"), year(n % 8 == 4 ? 1870 : 1930)) }
    date(unit('antichissima'), year(1530))
    40.times { |n| date(unit("s#{n}"), year(1930)) }
    get "/quality_checks/#{@fond.id}/units"
    assert_equal ['antichissima'], reported('suspect-dates')
  end

  test "unità: numeri molto diversi ma non pochi non sono fuori scala; complesso vuoto; altro gruppo" do
    get "/quality_checks/#{@fond.id}/units"
    assert_response :success
    assert_select 'p', text: /non contiene unità/

    (1..8).each { |n| unit("n#{n}", reference_number: n.to_s) }
    (1931..1938).each { |n| unit("a#{n}", reference_number: n.to_s) }
    get "/quality_checks/#{@fond.id}/units"
    assert_equal [], reported('outlier-references')
    get "/quality_checks/#{@fond.id}/fond"
    assert_select 'a[href=?]', "/quality_checks/#{@fond.id}/units"

    reset!
    login create_user('estraneo', create_group('Gruppo B') => 'author')
    get "/quality_checks/#{@fond.id}/units"
    assert_redirected_to '/'
  end
end
