require 'test_helper'

class AuthenticationTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @user  = create_user('autore_a', @group => 'author')
  end

  test "senza login si viene mandati alla pagina di accesso" do
    get '/fonds'
    assert_redirected_to '/users/login'
  end

  test "login con utente e password corretti" do
    login @user
    assert_response :redirect
    assert logged_in?
  end

  test "password sbagliata: nessun accesso" do
    login @user, 'sbagliata'
    refute logged_in?
  end

  test "utente disattivato: nessun accesso" do
    @user.update_column(:active, false)
    login @user
    refute logged_in?
  end

  test "account bloccato dopo troppi tentativi falliti" do
    Devise.maximum_attempts.times { login @user, 'sbagliata' }
    assert @user.reload.access_locked?
    login @user
    refute logged_in?, "con l'account bloccato anche la password giusta non deve bastare"
  end

  test "password SHA1 delle versioni precedenti: accesso e conversione in bcrypt" do
    salt = 'saltdiprova12345'
    digest = Devise::Encryptable::Encryptors::Sha1.digest(TestData::PASSWORD, User::LEGACY_SHA1_STRETCHES, salt, nil)
    @user.update_columns(encrypted_password: digest, password_salt: salt)
    login @user
    assert logged_in?
    assert @user.reload.encrypted_password.start_with?('$2'), "l'hash deve diventare bcrypt"
  end

  test "sessione scaduta dopo il timeout di inattività" do
    skip 'timeout di sessione disattivato' unless Devise.timeout_in
    login @user
    assert logged_in?
    travel(Devise.timeout_in + 1.minute) do
      refute logged_in?
    end
  end
end
