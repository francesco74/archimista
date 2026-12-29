require 'test_helper'

# Riordino delle unità (Riordina, reorder_rows) e scheda di un'unità nel cestino.
class UnitsReorderTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo R')
    @root  = fond_in_sequence('Fondo R')
    @a     = fond_in_sequence('Serie A', @root)
    @b     = fond_in_sequence('Serie B', @root)
    login create_user('autore_r', @group => 'author')
  end

  # come FondsController#create: il complesso riceve il suo numero nella sequenza
  def fond_in_sequence(name, parent = nil)
    fond = Fond.new(name: name, group_id: @group.id)
    fond.parent = parent if parent
    fond.save_new_in_sequence
    fond.reload
  end

  def reorder(fond, attributes, filter_ids: fond.unit_ids.sort, subtree: false)
    params = { reorder_attributes: attributes, filter_ids: filter_ids.join(',') }
    params[:include_subtree] = 'include_subtree' if subtree
    put "/fonds/#{fond.id}/units/reorder_rows", params: params, headers: { 'HTTP_REFERER' => "/fonds/#{fond.id}/units" }
  end

  def by_title(dir = 'asc')
    [{ attr_name: 'title', use_for_order: '1', direction: dir }]
  end

  def titles_by_sequence(fond)
    fond.units.reload.order(:sequence_number).pluck(:title)
  end

  def all_numbers
    Unit.where(fond_id: @root.subtree_ids).pluck(:sequence_number)
  end

  test "riordino per titolo di un complesso" do
    %w[C A B].each { |t| create_unit(@a, t) }
    reorder(@a, by_title)
    assert_response :redirect
    assert_match(/\AOrdine delle unità aggiornato/, flash[:notice])
    assert_equal %w[A B C], titles_by_sequence(@a)
    assert_equal %w[A B C], @a.units.reload.order(:position).pluck(:title)
  end

  test "riordino discendente e su un campo di unit_events" do
    %w[A B C].each { |t| create_unit(@a, t) }
    reorder(@a, by_title('desc'))
    assert_equal %w[C B A], titles_by_sequence(@a)

    dates = { 'A' => '1950-01-01', 'B' => '1900-01-01', 'C' => '1920-01-01' }
    @a.units.each do |u|
      # solo i campi usati dal riordino: le altre specifiche della data qui non servono
      UnitEvent.new(unit_id: u.id, preferred: true, start_date_from: dates[u.title],
                    end_date_from: dates[u.title]).save!(validate: false)
    end
    reorder(@a, [{ attr_name: 'start_date_from', table: 'unit_events', preferred: 'true', use_for_order: '1', direction: 'asc' }])
    assert_response :redirect
    assert_match(/\AOrdine delle unità aggiornato/, flash[:notice])
    assert_equal %w[B C A], titles_by_sequence(@a)
  end

  test "riordino esteso ai complessi discendenti" do
    sub = fond_in_sequence('Sottoserie A1', @a)
    %w[Z Y].each { |t| create_unit(@a, t) }
    %w[N M].each { |t| create_unit(sub, t) }
    reorder(@a, by_title, subtree: true)
    assert_response :redirect
    assert_match(/\AOrdine delle unità aggiornato/, flash[:notice])
    assert_equal %w[Y Z], titles_by_sequence(@a)
    assert_equal %w[M N], titles_by_sequence(sub)
    assert_equal all_numbers.size, all_numbers.uniq.size
  end

  test "riordino di un solo complesso non crea numeri doppi ne' tocca gli altri" do
    %w[C A B].each { |t| create_unit(@a, t) }
    %w[F E D].each { |t| create_unit(@b, t) }
    # numerazione del fondo che non segue l'albero: le unità di B prima di quelle di A
    b_ids = @b.units.order(:position).pluck(:id)
    a_ids = @a.units.order(:position).pluck(:id)
    (b_ids + a_ids).each_with_index { |id, i| Unit.where(id: id).update_all(sequence_number: i + 1) }
    before_b = Unit.where(id: b_ids).order(:id).pluck(:sequence_number)

    reorder(@a, by_title)
    assert_response :redirect
    assert_equal %w[A B C], titles_by_sequence(@a)
    assert_equal [4, 5, 6], Unit.where(id: a_ids).pluck(:sequence_number).sort
    assert_equal before_b, Unit.where(id: b_ids).order(:id).pluck(:sequence_number)
    assert_equal all_numbers.size, all_numbers.uniq.size
  end

  test "complessi fratelli con la stessa posizione non mescolano le unità" do
    Fond.where(id: [@a.id, @b.id]).update_all(position: 1)
    %w[A1 A2].each { |t| create_unit(@a, t) }
    %w[B1 B2].each { |t| create_unit(@b, t) }
    @root.reload.rebuild_external_sequence
    order = Unit.where(fond_id: [@a.id, @b.id]).order(:sequence_number).pluck(:fond_id)
    assert_equal 2, order.chunk_while { |x, y| x == y }.count,
                 "le unità di ogni complesso devono avere numeri consecutivi: #{order.inspect}"
  end

  test "campi e tabelle sconosciuti non arrivano nell'SQL" do
    %w[B A].each { |t| create_unit(@a, t) }
    [
      [{ attr_name: 'title; DROP TABLE units', use_for_order: '1' }],
      [{ attr_name: 'password', table: 'users', use_for_order: '1' }],
      [{ attr_name: 'title', table: 'units u, users', use_for_order: '1' }],
      [{ attr_name: 'start_date_from', table: 'unit_events', 'preferred = 1 OR 1' => '1', use_for_order: '1' }],
    ].each do |attributes|
      reorder(@a, attributes)
      assert_response :redirect, attributes.inspect
    end
    assert Unit.table_exists?
  end

  def by_reference(dir = 'asc')
    [{ attr_name: 'reference_order', use_for_order: '1', direction: dir }]
  end

  test "segnatura in ordine numerico, dai campi busta e fascicolo o dalla segnatura" do
    { 'e' => 'busta 10, fasc. 1', 'd' => 'b. 2, fasc. 10', 'g' => nil, 'c' => 'busta 2, fasc. 9', 'f' => 'registro 1' }.each do |title, ref|
      create_unit(@a, title).update_columns(reference_number: ref)
    end
    create_unit(@a, 'b').update_columns(folder_number: 1, file_number: 2)
    create_unit(@a, 'a').update_columns(folder_number: 1, file_number: 1)
    reorder(@a, by_reference)
    assert_response :redirect
    assert_match(/\AOrdine delle unità aggiornato/, flash[:notice])
    assert_equal %w[a b c d e f g], titles_by_sequence(@a)
    reorder(@a, by_reference('desc'))
    assert_equal %w[f e d c b a g], titles_by_sequence(@a), "senza segnatura in fondo anche in ordine decrescente"
  end

  test "segnatura in ordine numerico insieme a un altro campo e sui complessi discendenti" do
    sub = fond_in_sequence('Sottoserie A1', @a)
    [['Z', 'b. 2'], ['B', 'busta 1'], ['A', 'b. 001']].each { |t, ref| create_unit(@a, t).update_columns(reference_number: ref) }
    [['N', 'X.1'], ['M', 'IX.1']].each { |t, ref| create_unit(sub, t).update_columns(reference_number: ref) }
    reorder(@a, by_reference + by_title, subtree: true)
    assert_equal %w[A B Z], titles_by_sequence(@a)
    assert_equal %w[M N], titles_by_sequence(sub)
    assert_equal all_numbers.size, all_numbers.uniq.size
  end

  test "segnatura in ordine numerico: tempi accettabili con migliaia di unità" do
    now  = Time.current
    rows = (1..6000).to_a.reverse.each_with_index.map do |n, i|
      { title: "u#{n}", reference_number: "b. #{n}", fond_id: @a.id, root_fond_id: @root.id, ancestry_depth: 0,
        position: i + 1, sequence_number: i + 1, created_at: now, updated_at: now }
    end
    Unit.insert_all!(rows)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    Timeout.timeout(30) { reorder(@a, by_reference) }
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 15
    assert_equal (1..6000).map { |n| "u#{n}" }, titles_by_sequence(@a)
  end

  test "a parità del campo scelto le unità mantengono l'ordine che hanno" do
    %w[C A B].each { |t| create_unit(@a, t).update_columns(reference_number: 'busta 1') }
    [by_reference, by_reference('desc'), [{ attr_name: 'reference_number', use_for_order: '1', direction: 'asc' }]].each do |fields|
      reorder(@a, fields)
      assert_equal %w[C A B], titles_by_sequence(@a)
    end
  end

  test "la scheda di un'unità nel cestino si apre" do
    unit = create_unit(@a, 'Nel cestino')
    put "/fonds/#{@a.id}/move_to_trash", headers: { 'Accept' => 'application/json' }
    assert_response :success
    assert_nil unit.reload.sequence_number
    get "/units/#{unit.id}"
    assert_response :success
    assert_includes response.body, 'Unità nel cestino'
    get "/units/#{unit.id}/edit"
    assert_response :success
  end

  def state(*fonds)
    Unit.where(fond_id: fonds.map(&:id)).order(:id).pluck(:id, :position, :sequence_number)
  end

  def preview(fond, attributes, subtree: false)
    params = { reorder_attributes: attributes, filter_ids: fond.unit_ids.join(',') }
    params[:include_subtree] = 'include_subtree' if subtree
    put "/fonds/#{fond.id}/units/reorder_preview", params: params
    assert_response :success
  end

  def undo(fond, id = UnitReorder.last_undoable(@root.id)&.id)
    put "/fonds/#{fond.id}/units/undo_reorder", params: { reorder_id: id }
    assert_response :redirect
  end

  test "anteprima: mostra il nuovo ordine e non modifica nulla" do
    %w[B C D A].each { |t| create_unit(@a, t) }
    before = state(@a)
    preview(@a, by_title)
    # si sposta solo A: gli altri restano nello stesso ordine tra loro
    assert_select 'tbody tr', 4
    assert_select 'tr.reorder-moved', 1
    assert_equal %w[A B C D], css_select('tbody tr td:last-child').map { |td| td.text.strip }
    assert_select 'tr.reorder-moved td:nth-child(2)', text: '4'
    assert_equal before, state(@a)
    assert_equal 0, UnitReorder.count

    reorder(@a, by_title)
    preview(@a, by_title)
    assert_select '[data-reorder-unchanged]'
    preview(@a, [{ attr_name: 'inesistente', use_for_order: '1' }])
    assert_select 'p', text: /non è possibile/
  end

  test "annullare riporta posizioni e numeri di prima, un riordino alla volta" do
    sub = fond_in_sequence('Sottoserie A1', @a)
    %w[Z X Y].each { |t| create_unit(@a, t) }
    parent = create_unit(sub, 'N')
    %w[n2 n1].each { |t| create_unit(sub, t, parent: parent) }
    create_unit(sub, 'M')
    start = state(@a, sub)
    reorder(@a, by_title, subtree: true)
    middle = state(@a, sub)
    assert_not_equal start, middle
    reorder(@a, by_title('desc'))
    assert_not_equal middle, state(@a, sub)

    get "/fonds/#{@a.id}/units"
    assert_select '.reorder-undo form input[name=reorder_id][value=?]', UnitReorder.last.id.to_s
    assert_select '.reorder-undo', text: /Titolo \(decrescente\)/

    undo(@a)
    assert_equal middle, state(@a, sub)
    undo(@a)
    assert_equal start, state(@a, sub)
    undo(@a, UnitReorder.last.id)
    assert_match(/non si può annullare/, flash[:alert])
    assert_equal start, state(@a, sub)
  end

  test "annullare dopo aver aggiunto, tolto o spostato unità" do
    c, a, b = %w[C A B].map { |t| create_unit(@a, t) }
    create_unit(@b, 'altro')
    reorder(@a, by_title)
    b.destroy
    create_unit(@a, 'nuova')
    undo(@a)
    assert_equal %w[C A nuova], titles_by_sequence(@a)
    assert_equal all_numbers.size, all_numbers.uniq.size
  end

  test "annullare dopo aver spostato il complesso sotto un altro di primo livello; eliminarlo toglie lo storico" do
    %w[C A B].each { |t| create_unit(@a, t) }
    reorder(@a, by_title)
    record = UnitReorder.last
    other = Fond.create!(name: 'Altro fondo', group_id: @group.id, sequence_number: 1)
    create_unit(other, 'primo')
    @a.update!(parent: other)
    record.undo!
    assert_equal %w[C A B], titles_by_sequence(@a.reload)
    numbers = Unit.where(root_fond_id: other.id).pluck(:sequence_number).compact
    assert_equal numbers.uniq, numbers

    @a.destroy
    assert_equal 0, UnitReorder.count
  end

  test "riordino che non cambia nulla: niente da annullare; restano gli ultimi 10" do
    %w[A B].each { |t| create_unit(@a, t) }
    reorder(@a, by_title)
    assert_equal "Le unità erano già in quest'ordine", flash[:notice]
    assert_equal 0, UnitReorder.count
    12.times { |i| reorder(@a, by_title(i.even? ? 'desc' : 'asc')) }
    assert_equal UnitReorder::KEEP, UnitReorder.count
  end

  test "chi legge soltanto non vede l'anteprima né annulla" do
    %w[B A].each { |t| create_unit(@a, t) }
    reorder(@a, by_title)
    after = state(@a)
    id = UnitReorder.last.id
    reset!
    login create_user('lettore_r', @group => 'supervisor')
    put "/fonds/#{@a.id}/units/undo_reorder", params: { reorder_id: id }
    assert_redirected_to '/'
    put "/fonds/#{@a.id}/units/reorder_preview", params: { reorder_attributes: by_title, filter_ids: @a.unit_ids.join(',') }
    assert_redirected_to '/'
    assert_equal after, state(@a)
  end
end
