require 'test_helper'
require 'rake'

# Cronologia: chi ha modificato cosa, compresi i salvataggi che non passano dai modelli.
class RecordHistoryTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @other = create_group('Gruppo B')
    @fond  = create_fond(@group, 'Fondo A')
    @user  = create_user('autore_a', @group => 'author')
    @unit  = Unit.create!(title: 'Registro', fond_id: @fond.id, root_fond_id: @fond.id, sequence_number: 1)
    RecordChange.delete_all
    login @user
  end

  def last_for(record, **where)
    RecordChange.where(item_type: record.class.name, item_id: record.id, **where).order(:id).last
  end

  test "modifica di un'unità: prima e dopo, utente, date leggibili" do
    put "/units/#{@unit.id}", params: { unit: { title: 'Registro nuovo', content: "a\r\nb" } }
    change = last_for(@unit, part_type: nil)
    assert_equal ['update', @user.id, 'autore_a', @group.id, 'Registro nuovo'], [change.event, change.user_id, change.user_name, change.group_id, change.item_label]
    assert_equal ['Registro', 'Registro nuovo'], change.details['title']
    assert_empty change.details.keys & RecordHistory::IGNORED

    event = UnitEvent.new(unit_id: @unit.id, preferred: true, start_date_display: '1930', end_date_display: '1940',
                          start_date_from: '1930-01-01', end_date_from: '1940-01-01')
    event.save!(validate: false)
    event.end_date_display = '1950'
    event.save!(validate: false)
    change = last_for(@unit, part_type: 'UnitEvent')
    assert_equal({ 'full_display_date' => ['1930 - 1940', '1930 - 1950'] }, change.details)

    get "/record_changes", params: { item_type: 'Unit', item_id: @unit.id }
    assert_response :success
    assert_select 'td', text: 'Registro nuovo'
    assert_select 'th[scope=row]', text: 'Titolo'
    assert_select 'h2', text: 'Cronologia: Registro nuovo'
    get "/units/#{@unit.id}"
    assert_select 'a.am-history-link[href*="item_type=Unit"]'
  end

  test "salvare senza cambiare nulla non lascia tracce; una modifica annullata nemmeno" do
    @unit.save!
    @unit.update!(content: '')
    assert_equal 0, RecordChange.count
    Unit.transaction { @unit.update!(title: 'x'); raise ActiveRecord::Rollback }
    assert_equal 0, RecordChange.count
  end

  test "un collegamento compare in tutte e due le schede" do
    source = Source.create!(short_title: 'Inventario 1900', title: 'Inventario', source_type_code: 1, group_id: @group.id)
    link = RelUnitSource.create!(unit: @unit, source: source)
    assert_equal ['create', 'Inventario 1900'], last_for(@unit).then { |c| [c.event, c.part_label] }
    assert_equal ['create', 'Registro'], last_for(source, part_type: 'RelUnitSource').then { |c| [c.event, c.part_label] }
    link.destroy
    assert_equal 'destroy', last_for(@unit).event
  end

  test "tabella, classificazione, aggiunta e rimozione di massa, riordino, pubblicazione" do
    put "/units/#{@unit.id}/ajax_update", params: { unit: { title: 'Dalla tabella' } }, as: :json
    assert_equal({ 'title' => ['Registro', 'Dalla tabella'] }, last_for(@unit).details)

    child = Fond.create!(name: 'Serie', group_id: @group.id, parent: @fond, sequence_number: 2)
    put "/units/classify", params: { record_ids: [@unit.id], new_fond_id: child.id, format: 'json' }
    assert_response :success
    assert_equal child.id, @unit.reload.fond_id, flash.to_h.inspect
    assert_equal({ 'fond_id' => [@fond.id, child.id] }, last_for(@unit).details)
    assert_equal 2, RecordChange.where(item_type: 'Unit').count

    put "/fonds/#{@fond.id}/publish"
    assert_match(/1 livelli inferiori e 1 unità/, last_for(@fond, event: 'publish').note)

    Unit.create!(title: 'Altro', fond_id: child.id, root_fond_id: @fond.id)
    put "/fonds/#{child.id}/units/reorder_rows", params: { reorder_attributes: [{ attr_name: 'title', use_for_order: '1' }], filter_ids: child.unit_ids.join(',') }
    assert_equal 'Titolo', last_for(child, event: 'reorder').note

    Unit.bulk_delete([@unit.id])
    assert_equal 'Dalla tabella', last_for(@unit, event: 'destroy').item_label
    child.reload.destroy
    assert_match(/Eliminate 1 unità/, last_for(child, event: 'bulk_delete').note)
    assert last_for(child, event: 'destroy')
  end

  test "cestino e ripristino" do
    child = Fond.create!(name: 'Serie', group_id: @group.id, parent: @fond, sequence_number: 2)
    child.trash_subtree_with_external_sequence
    assert_equal [false, true], last_for(child).details['trashed'].map { |v| v || false }
    child.reload.restore_subtree_with_external_sequence
    assert_equal [true, false], last_for(child).details['trashed']
  end

  test "importazioni: in pausa, e la pausa finisce anche dopo un errore" do
    assert_raises(RuntimeError) { RecordHistory.pause { @unit.update!(title: 'importato'); raise 'x' } }
    assert_equal 0, RecordChange.count
    @unit.update!(title: 'a mano')
    assert_equal 1, RecordChange.count
  end

  test "si vedono solo le modifiche dei propri gruppi; filtri" do
    foreign = create_fond(@other, 'Fondo B')
    @unit.update!(title: 'Visibile <b>x</b>')
    get "/record_changes"
    assert_response :success
    assert_no_match(/Fondo B/, response.body)
    assert_no_match(%r{Visibile <b>}, response.body)
    get "/record_changes", params: { item_type: 'Fond', item_id: foreign.id }
    assert_select '.am-history-entry', 0
    get "/record_changes", params: { item_type: 'Unit', to: 1.year.ago.to_date.iso8601 }
    assert_select '.am-history-entry', 0
    get "/record_changes", params: { item_type: 'User', from: 'x', page: 'x' }
    assert_response :success
    assert_select '.am-history-entry'
  end

  test "pulizia delle voci vecchie" do
    @unit.update!(title: 'nuova')
    RecordChange.insert_all([{ item_type: 'Unit', item_id: 1, event: 'update', created_at: 3.years.ago }])
    Rails.application.load_tasks unless Rake::Task.task_defined?('history:prune')
    ENV['MESI'] = '24'
    capture_io { Rake::Task['history:prune'].execute }
    assert_equal 1, RecordChange.count
  ensure
    ENV.delete('MESI')
  end
end
