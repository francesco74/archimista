require 'test_helper'

# JavaScript e CSS
class AssetsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    login create_user('autore', @group => 'author')
  end

  test "i file di public/ hanno nell'indirizzo un'impronta del contenuto" do
    get '/'
    assert_response :success
    global = response.body[%r{/javascripts/global\.js\?v=(\w+)}, 1]
    assert global, "global.js senza versione"
    assert_equal Digest::SHA256.file(Rails.public_path.join('javascripts/global.js')).hexdigest[0, 10], global
    assert_match %r{/stylesheets/provincia\.css\?v=\w+}, response.body
  end

  test "un solo jQuery, il 3 della gemma, e niente librerie vecchie" do
    get '/'
    scripts = response.body.scan(/<script[^>]+src="([^"]+)"/).flatten
    assert scripts.none? { |s| s =~ /jquery-1\.|jquery-ui-1\.8|fancybox/ }, scripts.join("\n")
    app = Rails.application.assets ? Rails.application.assets['application.js'].to_s : ''
    skip 'asset pipeline non disponibile' if app.empty?
    assert_includes app, 'jQuery JavaScript Library v3.'
    assert_equal 1, app.scan('jQuery JavaScript Library v').size
  end
end
