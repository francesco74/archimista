require 'test_helper'

# URL inseriti nelle schede: diventano collegamenti solo se http/https, con le virgolette
# dell'attributo href sotto escape. Un javascript: arrivato da un import aef resta testo.
class ExternalLinksTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A')
    login create_user('autore_a', @group => 'author')
  end

  test "javascript: non diventa un collegamento, le virgolette non escono dall'attributo" do
    bad  = UnitUrl.create!(unit_id: @unit.id, url: 'https://example.org/x', note: 'nota')
    bad.update_column(:url, 'javascript:alert(1)')            # come dopo un import aef
    UnitUrl.create!(unit_id: @unit.id, url: 'https://example.org/a" onmouseover="alert(2)')

    get "/units/#{@unit.id}"
    assert_response :success
    assert_no_match(/href="javascript:/i, response.body)
    assert_includes response.body, 'javascript:alert(1)'     # mostrato come testo
    assert_includes response.body, 'href="https://example.org/a&quot; onmouseover=&quot;alert(2)"'
    assert_no_match(/onmouseover="/, response.body)              # nessun attributo vero
  end

  test "dal form un indirizzo senza http:// riceve http:// (anche su più righe e in maiuscolo)" do
    assert_equal 'http://javascript:alert(1)', UnitUrl.create!(unit_id: @unit.id, url: 'javascript:alert(1)').url
    assert_equal 'http://javascript:alert(1)// http://x',
                 UnitUrl.create!(unit_id: @unit.id, url: "javascript:alert(1)//\nhttp://x").url
    assert_equal 'HTTPS://example.org', UnitUrl.create!(unit_id: @unit.id, url: 'HTTPS://example.org').url
  end

  test "l'import aef pulisce gli URL come i form" do
    clean = ->(url) { u = UnitUrl.new(url: url); Import.new.send(:prv_clean_imported_url, u); u.url }
    assert_equal 'http://javascript:alert(1)', clean.('javascript:alert(1)')
    assert_equal 'https://example.org/a', clean.(' https://example.org/a ')
    assert_nil clean.(nil)
  end
end
