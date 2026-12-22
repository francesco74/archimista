require 'test_helper'

# Separazione tra gruppi (concern GroupAccess): un utente vede e modifica solo i dati
# dei propri gruppi, con i permessi del proprio ruolo.
class GroupPermissionsTest < ActionDispatch::IntegrationTest
  JSON_HEADERS = { 'Accept' => 'application/json' }.freeze

  setup do
    @group_a = create_group('Gruppo A')
    @group_b = create_group('Gruppo B')
    @fond_a  = create_fond(@group_a, 'Fondo A')
    @fond_b  = create_fond(@group_b, 'Fondo B')
    @unit_a  = create_unit(@fond_a, 'Unità A')
    @unit_b  = create_unit(@fond_b, 'Unità B')
  end

  def assert_denied
    assert_redirected_to root_url
    assert_equal I18n.t('access_denied'), flash[:alert]
  end

  test "un autore legge e modifica le unità del proprio gruppo" do
    login create_user('autore_a', @group_a => 'author')
    get "/units/#{@unit_a.id}"
    assert_response :success
    put "/units/#{@unit_a.id}/ajax_update", params: { unit: { title: 'Nuovo titolo' } }, headers: JSON_HEADERS
    assert_response :success
    assert_equal 'Nuovo titolo', @unit_a.reload.title
  end

  test "un autore non vede né modifica le unità di un altro gruppo" do
    login create_user('autore_a', @group_a => 'author')
    get "/units/#{@unit_b.id}"
    assert_denied
    get "/units/#{@unit_b.id}/edit"
    assert_denied
    put "/units/#{@unit_b.id}/ajax_update", params: { unit: { title: 'Manomesso' } }, headers: JSON_HEADERS
    assert_denied
    get "/units/#{@unit_b.id}/textfield_form", params: { field: 'unit[title]' }
    assert_denied
    get "/fonds/#{@fond_b.id}/units/grid", headers: JSON_HEADERS
    assert_denied
    get "/fonds/#{@fond_b.id}"
    assert_denied
    assert_equal 'Unità B', @unit_b.reload.title
  end

  test "un autore non sposta le proprie unità sotto un'unità di un altro gruppo" do
    login create_user('autore_a', @group_a => 'author')
    put "/units/#{@unit_a.id}", params: { unit: { parent_id: @unit_b.id } }
    assert_denied
    assert_nil @unit_a.reload.ancestry
  end

  test "un supervisore legge ma non modifica" do
    login create_user('supervisore_a', @group_a => 'supervisor')
    get "/units/#{@unit_a.id}"
    assert_response :success
    put "/units/#{@unit_a.id}/ajax_update", params: { unit: { title: 'Modifica' } }, headers: JSON_HEADERS
    assert_denied
    assert_equal 'Unità A', @unit_a.reload.title
  end

  test "un utente di più gruppi accede a ciascuno con il ruolo di quel gruppo" do
    login create_user('multi', @group_a => 'author', @group_b => 'supervisor')
    put "/units/#{@unit_a.id}/ajax_update", params: { unit: { title: 'A modificata' } }, headers: JSON_HEADERS
    assert_response :success
    put "/units/#{@unit_b.id}/ajax_update", params: { unit: { title: 'B modificata' } }, headers: JSON_HEADERS
    assert_denied
    assert_equal 'Unità B', @unit_b.reload.title
  end

  test "il superadmin accede a tutti i gruppi" do
    login create_user('super', @group_a => 'superadmin')
    get "/units/#{@unit_b.id}"
    assert_response :success
  end

  test "la griglia non modifica le colonne di struttura e di gruppo" do
    other_fond_a = create_fond(@group_a, 'Altro fondo A')
    login create_user('autore_a', @group_a => 'author')
    put "/units/#{@unit_a.id}/ajax_update", params: { unit: { fond_id: other_fond_a.id } }, headers: JSON_HEADERS
    assert_response :unprocessable_entity
    put "/units/#{@unit_a.id}/ajax_update", params: { unit: { ancestry: @unit_a.id.to_s } }, headers: JSON_HEADERS
    assert_response :unprocessable_entity
    assert_equal @fond_a.id, @unit_a.reload.fond_id
    assert_nil @unit_a.ancestry
  end

  # find("12abc") cerca il record 12: un id con un suffisso non deve saltare il controllo
  test "un id con suffisso non numerico non aggira il controllo del gruppo" do
    login create_user('autore_a', @group_a => 'author')
    get "/units/#{@unit_b.id}abc"
    assert_denied
    put "/units/#{@unit_b.id}x/ajax_update", params: { unit: { title: 'Manomesso' } }, headers: JSON_HEADERS
    assert_denied
    get "/reports/#{@fond_b.id}x/summary"
    assert_denied
    get "/reports/#{@fond_b.id}-1/dashboard"
    assert_denied
    put "/units/#{@unit_a.id}", params: { unit: { fond_id: "#{@fond_b.id}x" } }
    assert_denied
    assert_equal 'Unità B', @unit_b.reload.title
    assert_equal @fond_a.id, @unit_a.reload.fond_id
  end

  test "export AEF e XML: niente dati di altri gruppi né SQL nel target_id" do
    login create_user('autore_a', @group_a => 'author')
    get "/exports", params: { target_class: 'fond', target_id: @fond_b.id, mode: 'full' }, headers: JSON_HEADERS
    assert_denied
    get "/exports", params: { target_class: 'fond', target_id: "#{@fond_b.id}) OR (1=1", mode: 'full' }, headers: JSON_HEADERS
    assert_denied
    get "/exports/xml", params: { target_class: 'fond', target_id: "#{@fond_a.id}) OR (1=1", target_xml: 'icar' }, headers: JSON_HEADERS
    assert_denied
  end
end
