require 'test_helper'

# Elenchi: stato di pubblicazione come etichetta, azioni raccolte, barra dei comandi delle unità.
class ListsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A')
    login create_user('autore_a', @group => 'author')
  end

  test "elenco complessi: etichetta di stato e una sola colonna di azioni" do
    get "/fonds"
    assert_response :success
    assert_select '#status-bar nav.am-breadcrumb li.active', text: 'Complessi archivistici'
    assert_select 'table.table-sortable tbody tr', 1 do
      assert_select 'span.badge', text: /pubblicato/i
      assert_select 'td.am-actions a[href=?]', "/fonds/#{@fond.id}", text: 'Mostra'
      assert_select 'td.am-actions .dropdown-menu a.fondsplit, td.am-actions .dropdown-menu li.disabled'
    end
  end

  test "elenco unità: comandi sulle unità selezionate disattivati finché non si seleziona" do
    get "/fonds/#{@fond.id}/units"
    assert_response :success
    %w[mass-classify mass-remove mass-export].each do |id|
      assert_select "##{id}[disabled]"
    end
    assert_select '#view-options [aria-current=page]', text: /Elenco/
    assert_select '#view-options a[href=?]', "/fonds/#{@fond.id}/units/gridview", text: /Tabella/
    assert_select '#units-index span.badge'
  end

  test "elenchi senza vecchio titolo nella barra di stato" do
    %w[/headings /places /langs /reports].each do |path|
      get path
      assert_response :success, path
      assert_select '#status-bar h2', { count: 0 }, path
      assert_select '#status-bar nav.am-breadcrumb li.active', { count: 1 }, path
    end
  end
end
