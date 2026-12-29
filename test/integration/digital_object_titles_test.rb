require 'test_helper'

# Titoli e descrizioni degli oggetti digitali compilati in blocco.
class DigitalObjectTitlesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @serie = create_fond(@group, 'Serie', parent: @fond)
    @user  = create_user('autore_a', @group => 'author')
    @unit  = create_unit(@fond, "Registro dell'estimo", reference_number: 'b. 12', sequence_number: 1)
    @sub   = create_unit(@serie, 'Senza segnatura', sequence_number: 2)
    @images = [1, 2].map { |n| object(@unit, n) }
    @pdf    = object(@sub, 1, 'atto.PDF', 'application/pdf')
    RecordChange.delete_all
    login @user
  end

  # senza file: qui contano solo i dati della tabella
  def object(owner, position, file = "img_#{position}.jpg", type = 'image/jpeg', **attributes)
    row = { attachable_type: owner.class.name, attachable_id: owner.id, position: position, asset_file_name: file, asset_content_type: type,
            asset_file_size: 1, access_token: SecureRandom.hex, group_id: @group.id, created_at: Time.current, updated_at: Time.current }
    DigitalObject.insert!(row.merge(attributes))
    DigitalObject.order(:id).last
  end

  def titles
    DigitalObject.order(:id).pluck(:title)
  end

  test "anteprima e compilazione di una scheda" do
    get "/units/#{@unit.id}/digital_objects/titles"
    assert_response :success
    assert_select 'input[name=title][value=?]', '{segnatura}, {tipo} {numero}'

    get "/units/#{@unit.id}/digital_objects/titles", params: { preview: 1, title: '{segnatura}, {tipo} {numero} di {totale}', description: '{titolo}' }
    assert_select 'td', text: 'b. 12, immagine 2 di 2'
    assert_equal [nil, nil, nil], titles

    post "/units/#{@unit.id}/digital_objects/titles", params: { title: '{segnatura}, {tipo} {numero}', description: '{titolo}' }
    assert_redirected_to "/units/#{@unit.id}/digital_objects/titles"
    assert_equal ['b. 12, immagine 1', 'b. 12, immagine 2', nil], titles
    assert_equal ["Registro dell'estimo", @user.id], @images.first.reload.then { |o| [o.description, o.updated_by] }
    change = RecordChange.where(item_type: 'Unit', item_id: @unit.id).sole
    assert_equal [nil, "b. 12, immagine 1\nb. 12, immagine 2"], change.details['digital_object_titles']
    get "/record_changes", params: { item_type: 'Unit', item_id: @unit.id }
    assert_select 'th', text: 'Titoli degli oggetti digitali'
  end

  test "un intero complesso: solo i vuoti, oppure tutti; mai il cestino" do
    @images.first.update_columns(title: 'Scritto a mano')
    trashed = create_unit(@fond, 'Nel cestino')
    trashed.update_columns(sequence_number: nil)
    object(trashed, 1)
    post "/fonds/#{@fond.id}/digital_objects/titles", params: { tree: '1', title: '{segnatura}, {tipo} {numero}' }
    assert_equal ['Scritto a mano', 'b. 12, immagine 2', 'Documento PDF 1', nil], titles

    get "/fonds/#{@fond.id}/digital_objects/titles", params: { preview: 1, tree: '1', overwrite: '1', title: '{titolo} ({segnatura}) - {file}' }
    assert_select '.alert-warning', text: /3/
    post "/fonds/#{@fond.id}/digital_objects/titles", params: { tree: '1', overwrite: '1', title: '{titolo} ({segnatura}) - {file}' }
    assert_equal ["Registro dell'estimo (b. 12) - img_1", "Registro dell'estimo (b. 12) - img_2", 'Senza segnatura - atto', nil], titles

    # senza "tree" solo gli oggetti del complesso stesso
    get "/fonds/#{@fond.id}/digital_objects/titles", params: { preview: 1, title: 'x' }
    assert_select '#titling-preview + p', text: 'Non ci sono oggetti digitali.'
  end

  test "modelli sbagliati e permessi" do
    post "/units/#{@unit.id}/digital_objects/titles", params: { title: '{pippo} 1' }
    assert_response :unprocessable_entity
    assert_select '.alert-error', text: /\{pippo\}/
    post "/units/#{@unit.id}/digital_objects/titles", params: { title: ' ' }
    assert_response :unprocessable_entity
    post "/units/#{@unit.id}/digital_objects/titles", params: { title: "') OR 1=1 -- \\" }
    assert_equal ["') OR 1=1 -- \\", "') OR 1=1 -- \\", nil], titles

    other = create_group('Gruppo B')
    [create_user('lettore', @group => 'supervisor'), create_user('estraneo', other => 'author')].each do |user|
      reset!
      login user
      get "/units/#{@unit.id}/digital_objects/titles"
      assert_redirected_to '/'
      post "/units/#{@unit.id}/digital_objects/titles", params: { overwrite: '1', title: 'no' }
      assert_redirected_to '/'
    end
    assert_not_includes titles, 'no'
  end

  test "tutte le schede con oggetti digitali" do
    creator = Creator.create!(creator_type: 'C', group_id: @group.id, preferred_name: CreatorName.new(name: 'Comune', qualifier: 'A', preferred: true),
                              preferred_event: nil) rescue nil
    creator ||= Creator.new(creator_type: 'C', group_id: @group.id).tap { |c| c.save!(validate: false); CreatorName.create!(creator_id: c.id, name: 'Comune', preferred: true, qualifier: 'A') }
    source = Source.new(short_title: 'Inventario', title: 'Inventario', source_type_code: 1, group_id: @group.id).tap { |s| s.save!(validate: false) }
    [creator, source].each do |owner|
      image = object(owner, 1)
      path = "/#{owner.class.name.tableize}/#{owner.id}/digital_objects/titles"
      get path, params: { preview: 1, title: '{titolo}, {data}, {tipo}' }
      assert_response :success, path
      post path, params: { title: '{titolo}, {data}, {tipo}' }
      assert_match(/\A(Comune|Inventario), immagine\z/, image.reload.title)
    end
  end
end
