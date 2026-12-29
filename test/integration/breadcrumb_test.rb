require 'test_helper'

# Barra di stato con le briciole di pane: un solo modo per tornare indietro a ogni livello.
class BreadcrumbTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A')
    login create_user('autore_a', @group => 'author')
  end

  test "elenco unità: complessi, livello con il menu dei livelli, pulsante per la scheda del livello" do
    get "/fonds/#{@fond.id}/units"
    assert_response :success
    assert_select '#status-bar nav.am-breadcrumb' do
      assert_select 'a[href=?]', '/fonds', text: 'Complessi archivistici'
      assert_select '#jump-to-wrap #jump-to', text: /Fondo A/
      assert_select 'li.active[aria-current=page]', text: 'Unità archivistiche'
    end
    assert_select '#status-bar a[href=?]', "/fonds/#{@fond.id}/treeview", text: /Scheda del livello/
    assert_select '#status-bar a.to-index', count: 0
  end

  test "scheda unità: il percorso porta all'elenco delle unità del livello" do
    get "/units/#{@unit.id}/edit"
    assert_response :success
    assert_select '#status-bar nav.am-breadcrumb' do
      assert_select 'a[href=?]', "/fonds/#{@fond.id}/units", text: 'Unità archivistiche'
      assert_select 'a[href=?]', "/units/#{@unit.id}", text: 'Unità A'
      assert_select 'li.active', text: 'Modifica'
    end
    assert_select '#status-bar a.to-index', count: 0
  end

  test "albero del complesso: la prima briciola porta all'elenco dei complessi" do
    get "/fonds/#{@fond.id}/treeview"
    assert_response :success
    assert_select '#status-bar nav.am-breadcrumb a[href=?]', '/fonds', text: 'Complessi archivistici'
    assert_select '#status-bar a.to-index', count: 0
  end

  test "albero di un sottolivello: le briciole mostrano anche i livelli superiori" do
    child = create_fond(@group, 'Serie A1', parent: @fond)
    get "/fonds/#{child.id}/treeview"
    assert_response :success
    assert_select '#status-bar nav.am-breadcrumb' do
      assert_select 'li.am-tree-level a[href=?]', "/fonds/#{@fond.id}/treeview", text: 'Fondo A'
      assert_select 'li.am-tree-level a[href=?]', "/fonds/#{child.id}", text: 'Serie A1'
      assert_select 'li.active[aria-current=page]', text: 'Modifica'
    end
  end
end
