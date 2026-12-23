require 'test_helper'

# Gestione utenti: nessuno si assegna ruoli da solo, l'admin assegna solo author/admin nei propri gruppi.
class UsersTest < ActionDispatch::IntegrationTest
  setup do
    @group_a = create_group('Gruppo A')
    @group_b = create_group('Gruppo B')
  end

  def roles_of(user)
    user.reload.rel_user_groups.map { |r| [r.group_id, r.role] }.sort
  end

  test "un autore non si dà ruoli modificando il proprio profilo" do
    author = create_user('autore_a', @group_a => 'author')
    login author
    put "/users/#{author.id}", params: { user: { first_name: 'Nuovo',
          rel_user_groups_attributes: { '0' => { group_id: @group_a.id, role: 'superadmin' },
                                        '1' => { id: author.rel_user_groups.first.id, role: 'admin' } } } }
    assert_equal [[@group_a.id, 'author']], roles_of(author)
  end

  def create_user_request(username, roles)
    post '/users', params: { user: { username: username, first_name: 'N', last_name: 'U', email: "#{username}@example.invalid",
          password: TestData::PASSWORD, password_confirmation: TestData::PASSWORD,
          rel_user_groups_attributes: roles.each_with_index.to_h { |(g, r), i| [i.to_s, { group_id: g.id, role: r }] } } }
  end

  test "un admin crea utenti del proprio gruppo ma non superadmin" do
    login create_user('admin_a', @group_a => 'admin')
    create_user_request('nuovo', [[@group_a, 'author'], [@group_a, 'superadmin']])
    assert_equal [[@group_a.id, 'author']], roles_of(User.find_by!(username: 'nuovo'))
  end

  test "un admin non crea utenti in un gruppo non suo" do
    login create_user('admin_a', @group_a => 'admin')
    create_user_request('intruso', [[@group_a, 'author'], [@group_b, 'admin']])
    assert_redirected_to root_url
    assert_nil User.find_by(username: 'intruso')
  end

  test "un admin non modifica un superadmin" do
    superadmin = create_user('super', @group_a => 'superadmin')
    login create_user('admin_a', @group_a => 'admin')
    put "/users/#{superadmin.id}", params: { user: {
          rel_user_groups_attributes: { '0' => { id: superadmin.rel_user_groups.first.id, role: 'author' } } } }
    assert_equal [[@group_a.id, 'superadmin']], roles_of(superadmin)
  end

  test "l'indirizzo di un utente porta alla modifica, o all'elenco se non modificabile" do
    author = create_user('autore_a', @group_a => 'author')
    superadmin = create_user('super', @group_a => 'superadmin')
    login create_user('admin_a', @group_a => 'admin')
    get "/users/#{author.id}"
    assert_redirected_to edit_user_path(author)
    get "/users/#{superadmin.id}"
    assert_redirected_to users_path
  end

  test "l'indirizzo di un gruppo porta alla sua modifica" do
    login create_user('admin_a', @group_a => 'admin')
    get "/groups/#{@group_a.id}"
    assert_redirected_to edit_group_path(@group_a)
  end
end

# Import di zip con oggetti digitali: nessun file fuori da public/digital_objects (zip slip)
class ImportZipSlipTest < ActiveSupport::TestCase
  Entry = Struct.new(:name, :file) do
    def file? = file
  end

  test "solo voci attese dello zip finiscono in public/digital_objects" do
    import = Import.new
    base = Rails.root.join('public', 'digital_objects').to_s
    assert_equal "#{base}/abc123/original.jpg",
                 import.safe_digital_object_path(Entry.new('public/digital_objects/abc123/original.jpg', true))
    [
      'public/digital_objects/../../config/x/original.jpg',
      'public/digital_objects/abc/../../original.jpg',
      '../../etc/cron.d/original.jpg',
      '/etc/passwd',
      'public/digital_objects/abc123/original.rb',
      'public/digital_objects/abc123/evil.jpg',
    ].each do |name|
      assert_nil import.safe_digital_object_path(Entry.new(name, true)), name
    end
    assert_nil import.safe_digital_object_path(Entry.new('public/digital_objects/abc123/', false))
  end
end
