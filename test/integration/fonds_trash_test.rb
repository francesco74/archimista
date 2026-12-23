require 'test_helper'

# Cestino: l'eliminazione definitiva di un livello deve chiedere conferma.
# Prima :confirm stava fuori da data: e Rails non lo traduceva in data-confirm.
class FondsTrashTest < ActionDispatch::IntegrationTest
  test "l'eliminazione definitiva chiede conferma" do
    group = create_group('Gruppo A')
    root  = create_fond(group, 'Fondo A')
    child = create_fond(group, 'Serie cestinata', parent: root)
    child.trash_subtree_with_external_sequence
    login create_user('autore_a', group => 'author')
    get "/fonds/#{root.id}/trash"
    assert_response :success
    assert_select "a[data-method=delete][data-confirm][href=?]", "/fonds/#{child.id}/destroy_subtree"
    assert_select "a[confirm]", 0
  end
end
