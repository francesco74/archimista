require 'test_helper'

# Due persone sulla stessa scheda: chi salva per secondo non cancella il lavoro del primo.
class EditConflictTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @me    = create_user('autore_a', @group => 'author')
    @other = create_user('autore_b', @group => 'author')
    @unit  = create_unit(@fond, 'Registro', content: 'Testo', reference_number: '1')
    login @me
  end

  # l'altra persona salva mentre la scheda è aperta
  def other_saves(record = @unit, **attributes)
    Current.set(user: @other, request_id: 'altro') { record.class.find(record.id).update!(attributes) }
  end

  def version
    css_select('input[name=edit_version]').first['value']
  end

  def open_unit
    get "/units/#{@unit.id}/edit"
    assert_response :success
    version
  end

  def fields_of_page
    css_select('.am-conflict input[type=hidden]').map { |input| [input['name'], input['value']] }.
      reject { |name, _| name == 'authenticity_token' }
  end

  def resubmit(choices)
    data = fields_of_page + choices.to_a
    post css_select('.am-conflict').first['action'], params: URI.encode_www_form(data)
  end

  test "campi diversi: le due versioni si uniscono da sole" do
    opened = open_unit
    other_saves(content: 'Testo corretto da un altro')
    put "/units/#{@unit.id}", params: { edit_version: opened, unit: { title: 'Registro nuovo', content: 'Testo', reference_number: '1' } }
    assert_redirected_to "/units/#{@unit.id}"
    assert_equal ['Registro nuovo', 'Testo corretto da un altro'], @unit.reload.values_at(:title, :content)
    follow_redirect!
    assert_select '.alert-warning', text: /autore_b/
  end

  test "stesso campo: si sceglie, e non si salva nulla prima della scelta" do
    opened = open_unit
    other_saves(title: 'Titolo di B', content: 'Testo di B')
    params = { edit_version: opened, save_and_continue: 'Salva', unit: { title: 'Titolo di A', content: 'Testo', reference_number: '7' } }
    put "/units/#{@unit.id}", params: params
    assert_response :conflict
    assert_equal ['Titolo di B', '1'], @unit.reload.values_at(:title, :reference_number)
    assert_select '.am-conflict-field', count: 1
    assert_select '.am-conflict-value', text: 'Titolo di A'
    assert_select '.am-conflict-value', text: 'Titolo di B'

    resubmit('keep_theirs[f0]' => '')
    assert_redirected_to "/units/#{@unit.id}/edit"
    assert_equal ['Titolo di A', 'Testo di B', '7'], @unit.reload.values_at(:title, :content, :reference_number)
  end

  test "stesso campo: tenere la versione già salvata; una terza modifica fa ripetere il confronto" do
    opened = open_unit
    other_saves(title: 'Titolo di B')
    put "/units/#{@unit.id}", params: { edit_version: opened, unit: { title: 'Titolo di A', content: 'Testo di A' } }
    page = fields_of_page
    other_saves(content: 'Testo di B')
    post "/units/#{@unit.id}", params: URI.encode_www_form(page + [['keep_theirs[f0]', 'title']])
    assert_response :conflict
    assert_select '.am-conflict-field legend', count: 1, text: 'Contenuto'
    resubmit('keep_theirs[f0]' => '')
    assert_equal ['Titolo di B', 'Testo di A'], @unit.reload.values_at(:title, :content)
  end

  test "nessun avviso: nessuna modifica, modifiche proprie, stesso valore, form senza versione" do
    opened = open_unit
    put "/units/#{@unit.id}", params: { edit_version: opened, unit: { title: 'Uno' } }
    assert_response :redirect
    put "/units/#{@unit.id}", params: { edit_version: opened, unit: { title: 'Due' } }
    assert_response :redirect
    other_saves(title: 'Tre')
    put "/units/#{@unit.id}", params: { unit: { title: 'Quattro' } }
    assert_equal 'Quattro', @unit.reload.title
    opened = open_unit
    other_saves(title: 'Cinque')
    put "/units/#{@unit.id}", params: { edit_version: opened, unit: { title: 'Cinque' } }
    assert_response :redirect
  end

  test "un'unità spostata da un altro non torna al posto di prima" do
    child  = create_fond(@group, 'Serie', parent: @fond)
    opened = open_unit
    other_saves(fond_id: child.id)
    put "/units/#{@unit.id}", params: { edit_version: opened, unit: { title: 'Nuovo', fond_id: @fond.id, parent_id: '' } }
    assert_response :redirect
    assert_equal ['Nuovo', child.id], @unit.reload.values_at(:title, :fond_id)
  end

  test "parti della scheda: righe modificate, aggiunte e tolte da un altro" do
    url  = UnitUrl.create!(unit_id: @unit.id, url: 'http://a.example', note: 'uno')
    gone = UnitUrl.create!(unit_id: @unit.id, url: 'http://b.example', note: 'due')
    opened = open_unit
    Current.set(user: @other) do
      url.update!(note: 'corretto')
      gone.destroy
      UnitUrl.create!(unit_id: @unit.id, url: 'http://c.example')
    end
    rows = { '0' => { id: url.id, url: 'http://a.example', note: 'mio' }, '1' => { id: gone.id, url: 'http://b.example', note: 'due' } }
    put "/units/#{@unit.id}", params: { edit_version: opened, unit: { title: 'Nuovo', unit_urls_attributes: rows } }
    assert_response :conflict
    assert_select '.am-conflict-field legend', text: 'Collegamento web'
    page = fields_of_page

    resubmit('keep_theirs[p0]' => 'unit_urls_attributes')
    assert_response :redirect
    assert_equal ['corretto', nil], @unit.reload.unit_urls.order(:id).map(&:note)
    # l'altra scelta: la riga tolta non dà errore e quella aggiunta resta
    post "/units/#{@unit.id}", params: URI.encode_www_form(page + [['keep_theirs[p0]', '']])
    assert_response :redirect
    assert_equal ['mio', nil], @unit.reload.unit_urls.order(:id).map(&:note)
  end

  test "albero dei complessi: la risposta arriva nella finestra della scheda" do
    get "/fonds/#{@fond.id}/edit", xhr: true
    opened = version
    other_saves(@fond, name: 'Fondo di B')
    put "/fonds/#{@fond.id}/ajax_update", params: { edit_version: opened, fond: { name: 'Fondo di A' } }, xhr: true
    assert_response :success
    assert_select "form.am-conflict[data-node-id='node-#{@fond.id}'][data-node-description='Fondo di B']"
    resubmit('keep_theirs[f0]' => '')
    assert_equal 'Fondo di A', @fond.reload.name
  end

  test "tutti i form portano la versione della scheda" do
    records = {
      creators: Creator.new(creator_type: 'C', group_id: @group.id), custodians: Custodian.new(group_id: @group.id),
      projects: Project.new(name: 'P', group_id: @group.id), institutions: Institution.new(name: 'I', group_id: @group.id),
      document_forms: DocumentForm.new(name: 'D', group_id: @group.id), headings: Heading.new(name: 'H', heading_type: 'Persona', group_id: @group.id),
      anagraphics: Anagraphic.new(name: 'A', surname: 'B', group_id: @group.id), editors: Editor.new(first_name: 'E', last_name: 'F', group_id: @group.id),
      sources: Source.new(short_title: 'S', title: 'S', source_type_code: 1, group_id: @group.id)
    }
    admin = create_user('capo', @group => 'superadmin')
    reset!
    login admin
    records.each do |section, record|
      record.save!(validate: false)
      CreatorName.create!(creator_id: record.id, name: 'C', preferred: true, qualifier: 'A') if section == :creators
      CustodianName.create!(custodian_id: record.id, name: 'C', preferred: true, qualifier: 'OT') if section == :custodians
      get "/#{section}/#{record.id}/edit"
      assert_response :success, section.to_s
      assert_select 'form input[name=edit_version]', { count: 1 }, section.to_s
    end
  end
end
