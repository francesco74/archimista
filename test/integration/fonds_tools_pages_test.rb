require 'test_helper'

# Cestino e "Importa struttura" dei complessi in stile Bootstrap Italia.
class FondsToolsPagesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @root  = create_fond(@group, 'Fondo A')
    login create_user('autore_a', @group => 'author')
  end

  test "cestino: l'eliminazione definitiva chiede conferma" do
    child = create_fond(@group, 'Serie cestinata', parent: @root)
    child.trash_subtree_with_external_sequence
    get "/fonds/#{@root.id}/trash"
    assert_response :success
    assert_select 'table.am-trash tbody tr', 1
    # prima c'era :confirm fuori da data: e Rails non lo traduceva in data-confirm
    assert_select "a[data-method=delete][data-confirm][href=?]", "/fonds/#{child.id}/destroy_subtree"
    assert_select "a[confirm]", 0
    assert_select 'form button[type=submit]', text: /Ripristina/
    assert_select '#empty-trash.btn'
    assert_select '#content .span12 [style]', 0
  end

  test "cestino vuoto" do
    get "/fonds/#{@root.id}/trash"
    assert_response :success
    assert_select 'p', text: 'Non ci sono elementi nel cestino.'
    assert_select "a[href=?]", "/fonds/#{@root.id}/treeview"
  end

  test "importa struttura: campi con etichetta e regole accanto" do
    get "/fonds/save_a_tree"
    assert_response :success
    assert_select 'label[for="template-selector"]'
    assert_select 'select#template-selector'
    assert_select 'label[for="template-text"]'
    assert_select 'textarea#template-text[name=tree_template]'
    assert_select 'aside.am-note h2#tree-rules-title'
    assert_select 'button[data-bs-toggle=collapse][aria-controls="fond-types"][aria-expanded=false]'
    assert_select 'form.am-form [style], aside.am-note [style]', 0
  end
end
