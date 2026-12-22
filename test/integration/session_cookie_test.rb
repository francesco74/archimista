require 'test_helper'

class SessionCookieTest < ActionDispatch::IntegrationTest
  test "cookie di sessione con SameSite=Lax e HttpOnly" do
    login create_user('autore_a', create_group('Gruppo A') => 'author')
    cookie = Array(response.headers['Set-Cookie']).join("\n")
    assert_match(/_sample_app_session=/, cookie)
    assert_match(/samesite=lax/i, cookie)
    assert_match(/httponly/i, cookie)
  end
end
