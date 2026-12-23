require 'test_helper'

# Oggetti digitali: galleria e modifica in stile Bootstrap Italia, con comandi accessibili
# (icone con testo nascosto, caselle di selezione con etichetta, nessun id ripetuto).
class DigitalObjectsPagesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    login create_user('autore_a', @group => 'author')
    @object = DigitalObject.new(attachable: @fond, title: 'Pianta della villa',
                                asset_file_name: 'pianta.jpg', asset_content_type: 'image/jpeg',
                                asset_file_size: 1000, group_id: @group.id)
    @object.save!(validate: false)
  end

  test "galleria: comandi con testo per i lettori di schermo e selezione etichettata" do
    get "/fonds/#{@fond.id}/digital_objects"
    assert_response :success
    assert_select '#index-controls.am-toolbar a.btn-primary'
    assert_select 'input#toggle-all'
    assert_select 'label[for="toggle-all"]', text: 'Seleziona tutti'
    assert_select 'input[type=checkbox][aria-label]', minimum: 1
    assert_select '.actions .visually-hidden', minimum: 1
    assert_select '[pippo]', 0
    ids = css_select('[id]').map { |e| e['id'] }
    assert_equal ids.uniq, ids, "id ripetuti nella pagina"
  end

  test "modifica: anteprima e campi senza stili in linea, pubblicato con etichetta" do
    get "/fonds/#{@fond.id}/digital_objects/#{@object.id}/edit"
    assert_response :success
    assert_select '.am-asset-edit .am-asset-preview'
    assert_select '.am-asset-fields input#digital_object_title[value=?]', 'Pianta della villa'
    assert_select '.am-check input#digital_object_published'
    assert_select 'label[for="digital_object_published"]'
    assert_select 'label[for="digital_object_asset"]'
    assert_select '#record-main [style]', 0
    assert_select '#record-side'
  end

  test "briciole: percorso completo dell'unità e del complesso" do
    sub  = create_fond(@group, 'Serie B', parent: @fond)
    unit = create_unit(sub, 'Registro C')
    %W[/units/#{unit.id}/digital_objects /units/#{unit.id}/digital_objects/new].each do |path|
      get path
      assert_response :success
      crumbs = css_select('#status-bar nav.am-breadcrumb li.breadcrumb-item').map { |li| li.text.gsub('/', '').squish }
      assert_equal ['Complessi archivistici', 'Fondo A', 'Serie B', 'Unità archivistiche', 'Registro C'], crumbs[0, 5], path
      assert_select '#status-bar nav.am-breadcrumb a[href=?]', "/fonds/#{sub.id}/units", minimum: 1
      assert_select '#status-bar nav.am-breadcrumb a[href=?]', "/units/#{unit.id}"
    end

    get "/fonds/#{sub.id}/digital_objects"
    assert_response :success
    crumbs = css_select('#status-bar nav.am-breadcrumb li.breadcrumb-item').map { |li| li.text.gsub('/', '').squish }
    assert_equal ['Complessi archivistici', 'Fondo A', 'Serie B'], crumbs[0, 3]
    assert_select '#status-bar nav.am-breadcrumb a[href=?]', "/fonds/#{@fond.id}"
  end

  test "scheda unità: un solo link agli oggetti digitali, con il numero leggibile" do
    unit = create_unit(@fond, 'Registro D')
    obj = DigitalObject.new(attachable: unit, title: 'Carta 1', asset_file_name: 'c1.jpg',
                            asset_content_type: 'image/jpeg', asset_file_size: 1000, group_id: @group.id)
    obj.save!(validate: false)
    get "/units/#{unit.id}/edit"
    assert_response :success
    assert_select "a[href=?]", "/units/#{unit.id}/digital_objects", 1
    assert_select "a[href=?] span.badge.am-count", "/units/#{unit.id}/digital_objects", text: '1'
    assert_select 'a.badge', 0
  end

  test "pulsante Copia link IIIF solo con IIIF_SERVER_URL valorizzata, senza timestamp" do
    old = ENV['IIIF_SERVER_URL']
    ENV['IIIF_SERVER_URL'] = ''
    get "/fonds/#{@fond.id}/digital_objects"
    assert_select '.getiiiflink', 0

    ENV['IIIF_SERVER_URL'] = 'https://iiif.example.test/iiif/3/'
    get "/fonds/#{@fond.id}/digital_objects"
    assert_response :success
    url = css_select('button.getiiiflink[type=button]').first&.[]('data-url')
    assert url, 'pulsante IIIF mancante'
    assert_match %r{\Ahttps://iiif\.example\.test/iiif/3/digital_objects%2f\w+%2foriginal\.jpg\z}, url
    assert_select 'button.getiiiflink .visually-hidden', text: 'Copia link IIIF'
  ensure
    ENV['IIIF_SERVER_URL'] = old
  end
end
