require 'test_helper'

# Stato di completezza: schede, elenchi, filtri, modifica delle unità selezionate, ricerca.
class CompletenessTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @units = %w[Alfa Beta Gamma].each_with_index.map { |title, i| create_unit(@fond, title, sequence_number: i + 1) }
    login create_user('autore_a', @group => 'author')
  end

  def records
    names = { name: 'Nome di prova', preferred: true }
    { 'fonds' => @fond, 'units' => @units.first,
      'creators' => Creator.create!(group: @group, creator_type: 'C', preferred_name_attributes: names.merge(qualifier: 'A')),
      'custodians' => Custodian.create!(group: @group, preferred_name_attributes: names.merge(qualifier: 'OT')),
      'sources' => Source.create!(short_title: 'Inventario', title: 'Inventario', source_type_code: 1, group_id: @group.id),
      'projects' => Project.create!(name: 'Progetto', group: @group, start_year: 2020, end_year: 2021),
      'institutions' => Institution.create!(name: 'Istituzione', group: @group),
      'document_forms' => DocumentForm.create!(name: 'Forma', group: @group) }
  end

  test "ogni tipo di scheda: campo nel form, etichetta nell'anteprima, elenco e filtro" do
    records.each do |section, record|
      form = "/#{section}/#{record.id}/edit"
      get form, xhr: section == 'fonds'
      assert_response :success, section
      name = "#{section.singularize}[completeness]"
      assert_select "select[name='#{name}']", 1, section
      assert_select "label[for='#{section.singularize}_completeness']", 1, section

      put (section == 'fonds' ? "/fonds/#{record.id}/ajax_update" : "/#{section}/#{record.id}"), params: { section.singularize => { completeness: 'review' } }, xhr: section == 'fonds'
      assert_equal 'review', record.reload.completeness, section

      unless section == 'sources'
        get "/#{section}/#{record.id}"
        assert_select '#side-completeness .am-badge-review', { text: 'Da rivedere' }, section
      end

      list = section == 'units' ? "/fonds/#{@fond.id}/units" : "/#{section}"
      get list, params: { completeness: 'review' }
      assert_response :success, section
      assert_select 'td .am-badge-review', 1, section
      assert_select "select[name=completeness] option[selected][value=review]", 1, section
      get list, params: { completeness: 'draft' }
      assert_response :success, section
      assert_select 'td .am-badge-state', 0, section
      assert_match 'Nessuna scheda con lo stato scelto', response.body unless section == 'projects'
    end
  end

  test "unità selezionate: stato, cronologia, chi e quando" do
    @units[2].update!(completeness: 'complete')
    RecordChange.delete_all
    put "/fonds/#{@fond.id}/units/set_completeness", params: { record_ids: @units.map(&:id), completeness: 'complete' }
    assert_response :redirect
    assert_equal 'Stato di completezza aggiornato per 2 unità', flash[:notice]
    assert_equal %w[complete complete complete], @units.map { |unit| unit.reload.completeness }
    assert_equal User.find_by(username: 'autore_a').id, @units[0].updated_by
    assert_equal @units.first(2).map(&:id), RecordChange.where(item_type: 'Unit').order(:item_id).pluck(:item_id)
    get '/record_changes', params: { item_type: 'Unit', item_id: @units[0].id }
    assert_match 'Stato di completezza', response.body
    assert_match 'Completa', response.body

    put "/fonds/#{@fond.id}/units/set_completeness", params: { record_ids: [@units[0].id], completeness: 'none' }
    assert_nil @units[0].reload.completeness
    ['altro', ''].each do |state|
      put "/fonds/#{@fond.id}/units/set_completeness", params: { record_ids: [@units[1].id], completeness: state }
      assert_response :bad_request
      assert_equal 'complete', @units[1].reload.completeness
    end
  end

  test "filtro delle unità senza stato" do
    @units[0].update!(completeness: 'draft')
    get "/fonds/#{@fond.id}/units", params: { completeness: 'none' }
    assert_select '#units-index tbody tr', 2
    assert_select '#mass-completeness[disabled]'
    assert_select '#mass-completeness-modal form select[name=completeness]'
  end

  test "ricerca per solo stato di completezza" do
    @units[1].update!(completeness: 'review')
    get '/search', params: { completeness: 'review' }
    assert_response :success
    assert_select '.search-results li', 1
    assert_select '.search-results .am-badge-review', text: 'Da rivedere'
    get '/search', params: { completeness: '' }
    assert_select '.search-results', 0
  end

  test "chi consulta e chi è di un altro gruppo non lo modifica" do
    { 'supervisore' => { @group => 'supervisor' }, 'altro' => { create_group('Gruppo B') => 'author' } }.each do |name, roles|
      reset!
      login create_user(name, roles)
      put "/fonds/#{@fond.id}/units/set_completeness", params: { record_ids: [@units[0].id], completeness: 'draft' }
      assert_nil @units[0].reload.completeness, name
    end
  end

  test "non dipende dalla pubblicazione e non esce nei file di scambio" do
    unit = @units[0]
    unit.update!(completeness: 'draft', published: true)
    assert unit.reload.published
    assert_equal 'draft', unit.completeness
    [@fond, unit, *records.except('fonds', 'units').values].each { |record| refute_includes record.to_json(except: [:id]), 'completeness', record.class.name }
    refute_includes Export.new.send(:create_csv, [unit.id], {}), 'completeness'
    refute Unit.new(fond_id: @fond.id, title: 'X', completeness: 'altro').valid?
  end
end
