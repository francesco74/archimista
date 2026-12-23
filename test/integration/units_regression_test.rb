require 'test_helper'

# Errori 500 e falle corretti nella 4.0: non devono tornare.
class UnitsRegressionTest < ActionDispatch::IntegrationTest
  JSON_HEADERS = { 'Accept' => 'application/json' }.freeze

  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A', content: 'Contenuto originale')
    login create_user('autore_a', @group => 'author')
  end

  # --- textfield_form: il nome del campo finiva in @unit.send ---

  test "textfield_form apre il dialogo per una colonna di testo" do
    get "/units/#{@unit.id}/textfield_form", params: { field: 'unit[content]' }
    assert_response :success
    assert_includes response.body, 'Contenuto originale'
  end

  test "textfield_form non chiama metodi arbitrari" do
    %w[unit[destroy] unit[delete] unit[id] unit[fond_id] destroy unit[title]extra].each do |field|
      get "/units/#{@unit.id}/textfield_form", params: { field: field }
      assert_response :bad_request, field
    end
    get "/units/#{@unit.id}/textfield_form"
    assert_response :bad_request
    assert Unit.exists?(@unit.id), "l'unità non deve essere cancellata"
  end

  # --- griglia ---

  test "griglia senza colonne scelte usa quelle predefinite" do
    get "/fonds/#{@fond.id}/units/grid", headers: JSON_HEADERS
    assert_response :success
    assert_equal 1, response.parsed_body['records']
  end

  test "griglia: ordinamento e ricerca con valori ostili non arrivano nell'SQL" do
    create_unit(@fond, "Titolo con ' apice")
    [
      { sidx: 'title; DROP TABLE units', sord: 'asc' },
      { sidx: 'title', sord: 'asc, (SELECT SLEEP(5))' },
      { _search: 'true', title: "' OR 1=1 -- " },
      { _search: 'true', title: "apice" },
    ].each do |extra|
      get "/fonds/#{@fond.id}/units/grid", params: { rows: 10, page: 1 }.merge(extra), headers: JSON_HEADERS
      assert_response :success, extra.inspect
    end
    assert_equal 1, response.parsed_body['records'], 'la ricerca normale deve funzionare'
    assert Unit.exists?(@unit.id)
  end

  test "griglia: cookie delle colonne manomesso o illeggibile" do
    ["\x04\bo:\vObject\x00", 'non json', '["title","(SELECT 1)"]'].each do |value|
      cookies[:selected_attributes] = value
      get "/fonds/#{@fond.id}/units/grid", headers: JSON_HEADERS
      assert_response :success, value.inspect
    end
  end

  # --- altri errori 500 ---

  test "percorso di una scheda nuova, con e senza complesso" do
    get '/units/new/render_full_path', params: { fond_id: @fond.id }
    assert_response :success
    assert_includes response.body, 'Fondo A'
    get '/units/new/render_full_path'
    assert_response :success
    get "/units/#{@unit.id}/render_full_path"
    assert_response :success
  end

  test "sottoalbero del cestino di un complesso non cestinato" do
    get "/fonds/#{@fond.id}/trashed_subtree", headers: JSON_HEADERS
    assert_response :success
    assert_equal [], response.parsed_body
  end

  test "sottoalbero del cestino di un sottocomplesso cestinato" do
    child = create_fond(@group, 'Sottofondo', parent: @fond)
    child.update_columns(trashed: true)
    get "/fonds/#{child.id}/trashed_subtree", headers: JSON_HEADERS
    assert_response :success
    assert_equal child.id, response.parsed_body.first['id']
  end

  test "cancellazione di un'unità con autori SC2 e motivazioni di attribuzione" do
    author = Sc2Author.create!(unit_id: @unit.id, autn: 'Autore')
    Sc2AttributionReason.create!(sc2_author_id: author.id, autm: 'Firma')
    delete "/units/#{@unit.id}"
    assert_response :redirect
    refute Unit.exists?(@unit.id)
    refute Sc2AttributionReason.exists?(sc2_author_id: author.id)
  end

  test "export XML (EAD) del complesso con unità annidate" do
    child = create_unit(@fond, 'Sottounità', parent: @unit)
    get "/fonds/#{@fond.id}.xml"
    assert_response :success
    xml = Nokogiri::XML(response.body) { |c| c.strict }
    ids = xml.xpath('//*[starts-with(@id, "ARCH")]/@id').map(&:value)
    assert_equal ["ARCH#{@unit.id}", "ARCH#{child.id}"], ids, 'ogni unità una sola volta'
    outer = xml.at_xpath("//*[@id='ARCH#{@unit.id}']")
    inner = xml.at_xpath("//*[@id='ARCH#{child.id}']")
    assert_equal outer, inner.parent, 'la sottounità sta dentro la sua unità'
    assert_equal outer.name.succ, inner.name, 'livello cNN successivo'
  end

  # --- XSS ---

  test "titoli con HTML vengono mostrati come testo" do
    @unit.update_columns(title: '<script>alert("xss")</script><img src=x onerror=alert(1)>')
    get "/units/#{@unit.id}"
    assert_response :success
    refute_includes response.body, '<script>alert("xss")'
    refute_includes response.body, '<img src=x onerror'
    assert_includes response.body, '&lt;script&gt;'
  end
end

class EditorsRegressionTest < ActionDispatch::IntegrationTest
  test "elenco paginato con le frecce di will_paginate" do
    group = create_group('Gruppo A')
    25.times { |i| Editor.create!(first_name: "Nome#{i}", last_name: "Cognome#{i}", group_id: group.id) }
    login create_user('admin_a', group => 'admin')
    get '/editors', params: { page: 2 }
    assert_response :success
    assert_select '.current', text: '2'
    assert_includes response.body, '&#8592;'
  end

  test "scheda di un compilatore" do
    group  = create_group('Gruppo A')
    editor = Editor.create!(first_name: 'Mario', last_name: 'Rossi', group_id: group.id)
    login create_user('admin_a', group => 'admin')
    get "/editors/#{editor.id}"
    assert_response :success
    assert_includes response.body, 'Rossi'
  end
end

# CSRF: in test la protezione è spenta; qui si riaccende
class CsrfTest < ActionDispatch::IntegrationTest
  setup    { ActionController::Base.allow_forgery_protection = true }
  teardown { ActionController::Base.allow_forgery_protection = false }

  test "login senza token CSRF rifiutato" do
    group = create_group('Gruppo A')
    user  = create_user('autore_a', group => 'author')
    post '/users/login', params: { user: { login: user.username, password: TestData::PASSWORD } }
    refute logged_in?
  end

  test "modifica senza token CSRF rifiutata" do
    group = create_group('Gruppo A')
    unit  = create_unit(create_fond(group), 'Titolo')
    user  = create_user('autore_a', group => 'author')
    get '/users/login'
    token = response.body[/name="authenticity_token" value="([^"]+)"/, 1]
    post '/users/login', params: { authenticity_token: token, user: { login: user.username, password: TestData::PASSWORD } }
    assert logged_in?
    put "/units/#{unit.id}/ajax_update", params: { unit: { title: 'Senza token' } },
        headers: { 'Accept' => 'application/json', 'X-Requested-With' => 'XMLHttpRequest' }
    assert_response :unprocessable_entity
    assert_equal 'Titolo', unit.reload.title
  end
end

# Campi che assegna il server: permit! li accettava dal form.
class ServerManagedAttributesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A')
    login create_user('autore_a', @group => 'author')
  end


  test "autore e date della scheda non si impostano dal form" do
    other = create_user('altro', @group => 'author')
    put "/units/#{@unit.id}", params: { unit: { title: 'Titolo nuovo', created_by: other.id, updated_by: other.id,
                                                created_at: '2001-01-01 00:00:00', db_source: 'falso' } }
    @unit.reload
    assert_equal 'Titolo nuovo', @unit.title
    me = User.find_by(username: 'autore_a')
    assert_equal me.id, @unit.updated_by
    assert_not_equal other.id, @unit.created_by
    assert @unit.created_at.year > 2001
    assert_not_equal 'falso', @unit.db_source
  end

  test "aggiunta di più unità: autore e date dal server" do
    other = create_user('altro', @group => 'author')
    me = User.find_by(username: 'autore_a')
    post "/fonds/#{@fond.id}/units/add_rows", params: { number_of_rows: 2,
      unit: { root_fond_id: @fond.id, ancestry_depth: 0, fond_id: @fond.id, title: 'Nuova', created_by: other.id } }
    units = Unit.where(fond_id: @fond.id, title: 'Nuova').to_a
    assert_equal 2, units.size
    units.each do |u|
      assert_equal me.id, u.created_by
      assert_equal me.id, u.updated_by
      assert_in_delta Time.current, u.created_at, 120
    end
  end

  # --- progetti: senza filtri where("", {}) generava "WHERE " vuoto ---

  test "elenco progetti senza filtri e con filtri" do
    get "/projects"
    assert_response :success
    get "/projects", params: { q: "inventario", qpt: "x", qps: "y" }
    assert_response :success
  end

  # --- progetti: un anno mancante faceva fallire la validazione (nil >= ...) ---

  test "progetto senza anni o con un solo anno si salva; anni invertiti no" do
    group = Group.first || create_group('Gruppo progetti')
    assert Project.new(name: 'Senza anni', group: group).valid?
    assert Project.new(name: 'Solo inizio', group: group, start_year: 2020).valid?
    assert Project.new(name: 'Solo fine', group: group, end_year: 2021).valid?
    assert Project.new(name: 'Corretto', group: group, start_year: 2020, end_year: 2021).valid?
    invertito = Project.new(name: 'Invertito', group: group, start_year: 2022, end_year: 2020)
    assert_not invertito.valid?
    assert invertito.errors[:end_year].any?
  end
end
