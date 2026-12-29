require 'test_helper'

# Controlli di salute: rispondono senza accesso, e il secondo segnala il database fermo.
class HealthTest < ActionDispatch::IntegrationTest
  test "rispondono senza accesso e senza cookie" do
    %w[/up /up/ready].each do |path|
      get path
      assert_response :success
      assert_equal 'ok', response.body
      assert_nil response.headers['Set-Cookie']
    end
  end

  test "database non raggiungibile: l'applicazione è viva ma non pronta" do
    failing = Object.new
    def failing.select_value(*) = raise(ActiveRecord::ConnectionNotEstablished, 'no')
    base = ActiveRecord::Base.singleton_class
    original = ActiveRecord::Base.method(:connection)
    base.define_method(:connection) { failing }
    get '/up/ready'
    assert_response :service_unavailable
    assert_equal 'database', response.body
    get '/up'
    assert_response :success
  ensure
    base.define_method(:connection, original) if original
  end
end
