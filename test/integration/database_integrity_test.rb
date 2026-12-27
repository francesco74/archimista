require 'test_helper'
require 'rake'

# Dividi, nuovo complesso, cancellazione di unità e complessi, rake repair:orphans.
class DatabaseIntegrityTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo D')
    @root  = fond_in_sequence('Fondo D')
    @a     = fond_in_sequence('Serie A', @root)
    @b     = fond_in_sequence('Serie B', @root)
    login create_user('autore_d', @group => 'author')
  end

  def fond_in_sequence(name, parent = nil, group = @group)
    fond = Fond.new(name: name, group_id: group.id)
    fond.parent = parent if parent
    fond.save_new_in_sequence
    fond.reload
  end

  def numbers(root)
    Unit.where(fond_id: root.reload.subtree_ids).order(:sequence_number).pluck(:title, :sequence_number)
  end

  # scheda speciale con righe di secondo livello, doppia scheda e una lingua
  def add_card(unit)
    2.times { Sc2.new(unit_id: unit.id).save!(validate: false) }
    author = Sc2Author.new(unit_id: unit.id, autn: 'Autore').tap { |a| a.save!(validate: false) }
    Sc2AttributionReason.new(sc2_author_id: author.id).save!(validate: false)
    UnitLang.new(unit_id: unit.id, code: 'ita').save!(validate: false)
    IccdDescription.new(unit_id: unit.id).save!(validate: false)
  end

  CARD_MODELS = [Sc2, Sc2Author, Sc2AttributionReason, UnitLang, IccdDescription].freeze

  def card_rows
    CARD_MODELS.map(&:count)
  end

  test "dividi: il ramo diventa un fondo, con ordine e numeri giusti" do
    b1 = fond_in_sequence('B1', @b)
    b2 = fond_in_sequence('B2', @b)
    c  = fond_in_sequence('Serie C', @root)
    create_unit(@a, 'a')
    parent = create_unit(@b, 'b')
    create_unit(@b, 'b figlia', parent: parent)
    create_unit(b1, 'b1')
    create_unit(b2, 'b2')
    create_unit(c, 'c')

    post "/fonds/#{@root.id}/split", params: { new_root_id: @b.id }
    assert_redirected_to '/fonds'
    assert_equal 'Complessi archivistici divisi', flash[:notice]

    @b.reload
    assert @b.is_root?
    assert_equal 0, @b.ancestry_depth
    assert_not_nil @b.position
    assert_equal [['Serie B', 1, 0], ['B1', 2, 1], ['B2', 3, 1]],
                 @b.subtree.order(:sequence_number).pluck(:name, :sequence_number, :ancestry_depth)
    assert_equal [1, 2], [b1, b2].map { |f| f.reload.position }
    assert_equal [['b', 1], ['b figlia', 2], ['b1', 3], ['b2', 4]], numbers(@b)
    assert_equal [@b.id], Unit.where(fond_id: @b.subtree_ids).distinct.pluck(:root_fond_id)

    assert_equal [['Fondo D', 1], ['Serie A', 2], ['Serie C', 3]],
                 @root.subtree.order(:sequence_number).pluck(:name, :sequence_number)
    assert_equal [['a', 1], ['c', 2]], numbers(@root)
    assert_equal [1, 2], [@a, c].map { |f| f.reload.position }
  end

  test "dividi: rifiutato un complesso che non è di questo fondo" do
    altro = fond_in_sequence('Fondo altrui', nil, create_group('Gruppo E'))
    ramo  = fond_in_sequence('Ramo altrui', altro)
    post "/fonds/#{@root.id}/split", params: { new_root_id: ramo.id }
    assert_redirected_to '/fonds'
    assert_equal 'Divisione complessi archivistici fallita', flash[:alert]
    assert_equal altro.id, ramo.reload.parent_id
  end

  test "nuovo complesso dalla finestra: ha un numero e accetta unità dopo quelle dei livelli inferiori" do
    post '/fonds/ajax_create', params: { fond: { name: 'Fondo "nuovo"', group_id: @group.id } }, as: :json
    fond = Fond.find(response.parsed_body['id'])
    assert_equal 'Fondo "nuovo"', fond.name
    assert_equal 1, fond.sequence_number
    create_unit(fond_in_sequence('Livello', fond), 'sotto')
    create_unit(fond, 'sopra')
    assert_equal [['sopra', 1], ['sotto', 2]], numbers(fond)
  end

  test "unità in un fondo rimasto senza numero" do
    create_unit(@a, 'a')
    @root.update_column(:sequence_number, nil)
    create_unit(@root.reload, 'nella radice')
    assert_equal [['nella radice', 1], ['a', 2]], numbers(@root)
  end

  test "unità creata in un complesso nel cestino: senza numero" do
    create_unit(@a, 'a')
    @b.trash_subtree_with_external_sequence
    assert_nil create_unit(@b.reload, 'b').reload.sequence_number
    assert_equal 1, @a.units.first.sequence_number
  end

  test "Elimina sulle unità selezionate non lascia righe" do
    keep = create_unit(@a, 'resta')
    add_card(keep)
    before = card_rows
    gone = create_unit(@a, 'via')
    add_card(gone)
    add_card(create_unit(@a, 'via figlia', parent: gone))
    put "/fonds/#{@a.id}/units/remove_rows", params: { record_ids: [gone.id] }
    assert_equal 'Eliminate 2 unità', flash[:notice]
    assert_equal before, card_rows
    assert_equal 1, @a.reload.units_count
  end

  test "eliminare una sola unità non lascia righe" do
    before = card_rows
    unit = create_unit(@a, 'via')
    add_card(unit)
    unit.destroy
    assert_equal before, card_rows
  end

  test "eliminare un complesso cancella tutto il ramo e rinumera una volta sola" do
    sub = fond_in_sequence('A1', @a)
    before = card_rows
    3.times { |i| add_card(create_unit(@a, "a#{i}")) }
    3.times { |i| add_card(create_unit(sub, "s#{i}")) }
    create_unit(@b, 'b')
    updates = 0
    counter = ->(*, payload) { updates += 1 if payload[:sql].start_with?('UPDATE units, tmp_ordered_nodes') }
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') { delete "/fonds/#{@a.id}" }
    assert_response :redirect
    assert_equal 1, updates
    assert_not Fond.exists?(@a.id) || Fond.exists?(sub.id)
    assert_equal before, card_rows
    assert_equal [['b', 1]], numbers(@root)
  end

  test "svuota cestino" do
    add_card(create_unit(@a, 'a'))
    create_unit(@b, 'b')
    @a.trash_subtree_with_external_sequence
    delete "/fonds/#{@root.id}/destroy_subtree"
    assert_response :redirect
    assert_not Fond.exists?(@a.id)
    assert_equal [0] * CARD_MODELS.size, card_rows
    assert_equal [['b', 1]], numbers(@root)
  end

  test "repair:orphans conta e, solo con ESEGUI=si, cancella" do
    Rails.application.load_tasks unless Rake::Task.task_defined?('repair:orphans')
    keep = create_unit(@a, 'resta')
    add_card(keep)
    before = card_rows
    gone = create_unit(@a, 'via')
    add_card(gone)
    Unit.where(id: gone.id).delete_all
    with_orphans = card_rows

    out = run_orphans
    assert_match(/2  sc2s$/, out)
    assert_match(/1  sc2_attribution_reasons$/, out)
    assert_match(/Nessuna modifica/, out)
    assert_equal with_orphans, card_rows

    run_orphans('ESEGUI' => 'si')
    assert_equal before, card_rows
    assert_empty OrphanCleaner.new.counts
  end

  def run_orphans(env = {})
    old = env.keys.to_h { |k| [k, ENV[k]] }
    env.each { |k, v| ENV[k] = v }
    Rake::Task['repair:orphans'].reenable
    capture_io { Rake::Task['repair:orphans'].invoke }.first
  ensure
    old.each { |k, v| ENV[k] = v }
  end
end
