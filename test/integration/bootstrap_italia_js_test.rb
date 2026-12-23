require 'test_helper'

# Schede, menu a tendina e avvisi con gli attributi di Bootstrap Italia (Bootstrap 5):
# il JavaScript di Bootstrap 2 non c'è più, quindi data-toggle / data-target / data-dismiss
# non li gestirebbe nessuno.
class BootstrapItaliaJsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    @unit  = create_unit(@fond, 'Unità A')
    login create_user('autore_a', @group => 'author')
  end

  def assert_no_bs2_attributes
    assert_select '[data-toggle], [data-dismiss]', 0
  end

  # ogni scheda apre un pannello che esiste; una sola scheda attiva, con il suo pannello
  def assert_bs5_tabs(min)
    links = css_select('.nav-tabs a[data-bs-toggle=tab]')
    assert links.size >= min, "attese almeno #{min} schede, trovate #{links.size}"
    links.each do |a|
      target = a['href'].delete_prefix('#')
      assert_includes a['class'].split, 'nav-link'
      assert_equal 'presentation', a.parent['role']
      assert_equal 'tablist', a.parent.parent['role']
      assert_equal 'tab', a['role']
      assert_equal target, a['aria-controls']
      assert_select ".tab-content > .tab-pane##{target}", { minimum: 1 }, "pannello #{target} mancante"
    end
    active = css_select('.nav-tabs a.nav-link.active[data-bs-toggle=tab]')
    assert_equal 1, active.size
    assert_equal 'true', active.first['aria-selected']
    assert_select ".tab-pane.active#{active.first['href']}"
  end

  test "schede dei moduli" do
    get "/units/#{@unit.id}/edit"
    assert_response :success
    assert_bs5_tabs(5)
    assert_no_bs2_attributes

    get "/fonds/#{@fond.id}/edit", xhr: true
    assert_response :success
    assert_bs5_tabs(6)
    assert_no_bs2_attributes

    creator = Creator.create!(group: @group, creator_type: 'C',
                              preferred_name_attributes: { name: 'Comune di prova', preferred: true, qualifier: 'A' })
    get "/creators/#{creator.id}/edit"
    assert_response :success
    assert_bs5_tabs(5)
    assert_no_bs2_attributes
  end

  test "stampe ed esportazioni: la prima scheda è già attiva senza JavaScript" do
    %w[/reports /exports].each do |path|
      get path
      assert_response :success
      assert_bs5_tabs(3)
      assert_select '.nav-tabs a.nav-link.active[href="#fonds"]'
    end
  end

  test "menu a tendina con data-bs-toggle" do
    get "/fonds/#{@fond.id}/units"
    assert_response :success
    assert_select '#jump-to[data-bs-toggle=dropdown][data-bs-auto-close=outside][aria-expanded=false] + #jump-to-dialog.dropdown-menu'
    assert_no_bs2_attributes

    get "/creators"
    assert_response :success
    assert_select 'a.dropdown-toggle.new[data-bs-toggle=dropdown][role=button] + ul.dropdown-menu li', 3
    assert_no_bs2_attributes

    get "/"
    assert_response :success
    assert_select 'a[href="#add_fond_modal"][data-bs-toggle=modal]'
    assert_no_bs2_attributes
  end

  test "ricerca: le schede dei risultati sono link con la pagina corrente indicata" do
    get "/search", params: { q: 'Unità', fond_ids: [@fond.id] }
    assert_response :success
    assert_select '#search-scopes li.nav-item > a.nav-link.active[aria-current=page]', 1
  end

  test "avviso di errore chiudibile con Bootstrap Italia" do
    # gli autori non accedono alle anagrafiche: si torna alla bacheca con l'avviso
    get "/anagraphics"
    follow_redirect!
    assert_select '.alert .btn-close[data-bs-dismiss=alert][aria-label]', { minimum: 1 }
    assert_no_bs2_attributes
  end
end
