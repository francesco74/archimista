require 'test_helper'

# Correzioni dal test WCAG con axe: ogni campo ha un nome accessibile, le immagini un testo
# alternativo, niente id ripetuti nelle caselle di selezione delle unità.
class AccessibilityFixesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A')
    create_unit(@fond, 'Unità B')
    login create_user('admin_a', @group => 'admin')
  end

  test "date: ogni campo ha un nome che dice quale estremo" do
    get "/units/#{@unit.id}/edit"
    assert_response :success
    %w[start end].each do |bound|
      which = bound == 'start' ? 'estremo iniziale' : 'estremo finale'
      assert_select "#unit_events_attributes_0_#{bound}_date_spec[aria-label=?]", "Specificazione, #{which}"
      assert_select "#unit_events_attributes_0_#{bound}_date_from_year[aria-label=?]", "Anno, #{which}"
      assert_select "#unit_events_attributes_0_#{bound}_date_from_month[aria-label=?]", "Mese, #{which}"
      assert_select "#unit_events_attributes_0_#{bound}_century[aria-label=?]", "Secolo, #{which}"
    end
    assert_select 'label[for="archidate-text-note"]'
  end

  test "elenco unità: caselle con nome e senza id ripetuti" do
    get "/fonds/#{@fond.id}/units"
    assert_response :success
    assert_select 'label[for="chk-do-not-paginate-units"]'
    assert_select '#select-all-records[aria-label]'
    assert_select 'input.selected-record-id[aria-label^="Seleziona: "]', 2
    ids = css_select('[id]').map { |e| e['id'] }
    assert_equal ids.uniq, ids, "id ripetuti nella pagina"
  end

  test "moduli: etichette collegate ai campi" do
    get "/editors/new"
    assert_select 'label[for="editor_first_name"]'
    assert_select 'label[for="editor_last_name"]'
    get "/headings/new"
    assert_select 'label[for="heading_name"]'
    assert_select 'label[for="heading_dates"]'
    get "/projects"
    assert_select 'select#qpt[aria-label]'
    assert_select 'select#qps[aria-label]'
  end

  test "galleria: le miniature hanno un testo alternativo" do
    obj = DigitalObject.new(attachable: @fond, title: 'Pianta', asset_file_name: 'pianta.jpg',
                            asset_content_type: 'image/jpeg', asset_file_size: 1000, group_id: @group.id)
    obj.save!(validate: false)
    get "/fonds/#{@fond.id}/digital_objects"
    assert_response :success
    assert_select '#sortable img:not([alt])', 0
    get "/digital_objects/all"
    assert_select 'img:not([alt])', 0
  end
end
