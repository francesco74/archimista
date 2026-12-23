require 'test_helper'

# Ricerca nelle schede (SearchController / RecordSearch)
class SearchTest < ActionDispatch::IntegrationTest
  setup do
    @group_a = create_group('Gruppo A')
    @group_b = create_group('Gruppo B')
    @fond_a  = create_fond(@group_a, 'Archivio comunale')
    @sub_a   = create_fond(@group_a, 'Serie carteggio', parent: @fond_a)
    @other_a = create_fond(@group_a, 'Archivio parrocchiale')
    @fond_b  = create_fond(@group_b, 'Archivio notarile')
    # numerazione dei complessi, come la assegna l'applicazione (serve al calcolo della sequenza delle unità)
    [@fond_a, @sub_a, @other_a, @fond_b].each_with_index { |f, i| f.update_column(:sequence_number, i + 1) }
    @unit_title = create_unit(@sub_a, 'Lettera sulla città di Lucca', published: true)
    @unit_note  = create_unit(@fond_a, 'Registro', physical_description: 'Coperta in pergamena rigida', published: false)
    @unit_other = create_unit(@other_a, 'Pergamena sciolta', published: true)
    @unit_b     = create_unit(@fond_b, 'Pergamena del notaio', published: true)
    UnitIdentifier.create!(unit_id: @unit_title.id, identifier: 'SEGN-4711')
    login create_user('autore_a', @group_a => 'author')
  end

  def titles
    response.body.scan(%r{<a [^>]*class="search-title"[^>]*>(.*?)</a>}m).flatten.map { |t| t.gsub(/<[^>]+>/, '') }
  end

  test "senza termini mostra solo il modulo" do
    get '/search'
    assert_response :success
    assert_select 'form#search-form'
    assert_select '#search-scopes', 0
  end

  test "cerca in tutti i campi, senza distinguere accenti, solo nel proprio gruppo" do
    get '/search', params: { q: 'pergamena' }
    assert_response :success
    assert_equal ['Registro', 'Pergamena sciolta'].sort, titles.sort
    assert_includes response.body, '<mark>pergamena</mark>'    # estratto dal campo descrizione fisica

    get '/search', params: { q: 'citta' }
    assert_equal ['Lettera sulla città di Lucca'], titles

    get '/search', params: { q: '4711', field: 'reference' }
    assert_equal ['Lettera sulla città di Lucca'], titles
  end

  test "campo, modo e stato di pubblicazione" do
    get '/search', params: { q: 'pergamena', field: 'display_name' }
    assert_equal ['Pergamena sciolta'], titles

    get '/search', params: { q: 'registro lettera', mode: 'any' }
    assert_equal ['Lettera sulla città di Lucca', 'Registro'].sort, titles.sort
    get '/search', params: { q: 'registro lettera' }
    assert_empty titles

    get '/search', params: { q: 'città di lucca', mode: 'phrase' }
    assert_equal ['Lettera sulla città di Lucca'], titles
    get '/search', params: { q: 'lucca di città', mode: 'phrase' }
    assert_empty titles

    get '/search', params: { q: 'pergamena', published: '0' }
    assert_equal ['Registro'], titles
    assert_select '.badge', text: 'Non pubblicata'
  end

  test "filtro per complesso con i sottocomplessi" do
    get '/search', params: { fond_ids: [@fond_a.id] }
    assert_equal ['Lettera sulla città di Lucca', 'Registro'].sort, titles.sort
    get '/search', params: { q: 'pergamena', fond_id: @other_a.id }
    assert_equal ['Pergamena sciolta'], titles
  end

  test "caratteri speciali e testo nei risultati sono protetti" do
    get '/search', params: { q: '100%_x' }
    assert_response :success
    assert_empty titles
    get '/search', params: { q: '<script>alert(1)</script>' }
    assert_response :success
    assert_not_includes response.body, '<script>alert(1)</script>'
  end

  test "complessi di altri gruppi non sono ammessi nei filtri" do
    get '/search', params: { q: 'pergamena', fond_ids: [@fond_b.id] }
    assert_redirected_to root_url
    get '/search', params: { fond_id: @fond_b.id }
    assert_redirected_to root_url
  end
end
