require 'test_helper'

# Occorrenze multiple: si vedono e si uniscono solo le fonti del proprio gruppo
# (l'unione è protetta da GroupAccess; l'elenco mostrava anche le fonti omonime degli altri gruppi).
class MultipleOccoursTest < ActionDispatch::IntegrationTest
  setup do
    @group_a = create_group('Gruppo A')
    @group_b = create_group('Gruppo B')
    type = SourceType.first || SourceType.create!(code: 1, source_type: 'Bibliografia')
    @a1, @a2 = 2.times.map { |i| Source.create!(group: @group_a, source_type_code: type.code, short_title: 'Doppia', title: "Fonte A#{i}") }
    @b1 = Source.create!(group: @group_b, source_type_code: type.code, short_title: 'Doppia', title: 'Fonte B')
  end

  test "un utente di un altro gruppo non unisce (e quindi non cancella) le fonti" do
    login create_user('autore_b', @group_b => 'author')
    post "/multiple_occours/#{@a1.id}/merge"
    assert_redirected_to root_url
    assert Source.exists?(@a2.id), 'la fonte duplicata del gruppo A non deve essere cancellata'
  end

  test "un supervisore non unisce le fonti del proprio gruppo" do
    login create_user('supervisore_a', @group_a => 'supervisor')
    post "/multiple_occours/#{@a1.id}/merge"
    assert_redirected_to root_url
    assert Source.exists?(@a2.id)
  end

  test "elenco: solo le fonti del proprio gruppo; l'autore unisce i duplicati" do
    login create_user('autore_a', @group_a => 'author')
    get "/multiple_occours"
    assert_response :success
    assert_select 'table.am-occurrences tbody tr', 2
    assert_select 'td', text: /Fonte B/, count: 0
    post "/multiple_occours/#{@a1.id}/merge"
    assert_redirected_to multiple_occours_url
    assert_not Source.exists?(@a2.id)
    assert Source.exists?(@b1.id), 'le fonti omonime degli altri gruppi restano'
  end
end
