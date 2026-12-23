require 'test_helper'

# Finestre modali in Bootstrap Italia (Bootstrap 5): struttura .modal-dialog > .modal-content,
# titolo collegato con aria-labelledby, pulsante di chiusura con nome, niente attributi di
# Bootstrap 2 (data-toggle="modal", data-dismiss) che nessuno gestirebbe più.
class ModalsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A')
    @user  = create_user('autore_a', @group => 'author')
  end

  def assert_bs5_modals(min = 1)
    modals = css_select('div.modal')
    assert modals.size >= min, "attese almeno #{min} finestre modali"
    modals.each do |m|
      id = m['id']
      assert_select m, '> .modal-dialog > .modal-content', 1, "#{id}: struttura Bootstrap 5"
      title_id = m['aria-labelledby']
      assert title_id.present?, "#{id}: aria-labelledby mancante"
      assert_select m, "##{title_id}", 1, "#{id}: il titolo #{title_id} non esiste"
      assert_select m, '.modal-header .btn-close[aria-label][data-bs-dismiss=modal]', 1, "#{id}: chiusura"
      assert_not m['class'].split.include?('hide'), "#{id}: classe hide di Bootstrap 2"
    end
    assert_select '[data-toggle=modal], [data-dismiss=modal]', 0
  end

  def assert_labels_point_to_fields
    css_select('div.modal label[for]').each do |label|
      assert_select "##{label['for']}", { minimum: 1 }, "etichetta per #{label['for']} senza campo"
    end
  end

  test "elenco dei complessi e delle unità" do
    login @user
    get "/fonds"
    assert_response :success
    assert_bs5_modals
    get "/fonds/#{@fond.id}/units"
    assert_response :success
    assert_bs5_modals(5)
    assert_select 'button[data-bs-toggle=modal][data-bs-target="#mass-classify-modal"]'
    assert_select '#mass-classify-modal .modal-dialog.modal-lg'
  end

  test "vista tabellare e scheda unità" do
    login @user
    get "/fonds/#{@fond.id}/units/gridview"
    assert_response :success
    assert_bs5_modals
    get "/units/#{@unit.id}/edit"
    assert_response :success
    assert_bs5_modals
    # i link dei vocabolari aperti li apre il JavaScript, non data-bs-toggle
    assert_select '.sc2_openedvoc_link[data-bs-toggle]', 0
  end

  test "utente con più gruppi: finestre di scelta del gruppo con etichetta collegata" do
    other = create_group('Gruppo B')
    RelUserGroup.create!(user_id: @user.id, group_id: other.id, role: 'author')
    login @user
    %w[/fonds /creators /custodians /sources /projects /institutions /document_forms /editors /headings].each do |path|
      get path
      assert_response :success, path
      assert_bs5_modals
      assert_labels_point_to_fields
    end
  end
end
