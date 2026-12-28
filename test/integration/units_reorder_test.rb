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
    assert_equal 'Ordine delle unità aggiornato', flash[:notice]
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
    assert_equal 'Ordine delle unità aggiornato', flash[:notice]
    assert_equal %w[B C A], titles_by_sequence(@a)
  end

  test "riordino esteso ai complessi discendenti" do
    sub = fond_in_sequence('Sottoserie A1', @a)
    %w[Z Y].each { |t| create_unit(@a, t) }
    %w[N M].each { |t| create_unit(sub, t) }
    reorder(@a, by_title, subtree: true)
    assert_response :redirect
    assert_equal 'Ordine delle unità aggiornato', flash[:notice]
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
    assert_equal 'Ordine delle unità aggiornato', flash[:notice]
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
end
