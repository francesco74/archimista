require 'test_helper'

# Vocabolari, "Informazioni e Copyright" e "Sito pubblico" in stile Bootstrap Italia:
# percorso verso i vocabolari, tabelle con intestazioni, niente stili in linea.
class VocabulariesPagesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    login create_user('autore_a', @group => 'author')
  end

  test "indice dei vocabolari a riquadri, con collegamenti alle liste" do
    get "/vocabularies"
    assert_response :success
    assert_select '.am-report-cards a[href="/creator_corporate_types"]'
    assert_select '.am-report-cards a[href="/custodian_types"]'
    assert_select '.am-report-cards a[href="/source_types"]'
    assert_select '.am-report-cards a[href="/places"]'
    assert_select '.am-report-cards a[href="/langs"]'
    assert_select '.am-report-card-off', 1
  end

  test "le liste dei vocabolari riportano al loro indice" do
    %w[/creator_corporate_types /custodian_types /source_types /activities /places /langs].each do |path|
      get path
      assert_response :success, path
      assert_select 'nav.am-breadcrumb a[href="/vocabularies"]', { count: 1 }, path
    end
  end

  test "lingue: tabella con intestazioni complete" do
    get "/langs"
    assert_response :success
    assert_select 'table.am-vocabulary thead th[scope=col]', 4
    assert_select '.icon-ok', 0
  end

  test "informazioni: sezioni con titoli e licenza richiudibile" do
    get "/about"
    assert_response :success
    assert_select '.am-about h2', minimum: 4
    assert_select '.am-about li', text: /Bernardino Pasinelli/
    assert_select 'details.am-about-license summary'
    assert_select '.am-about [style]', 0
    assert_select '.am-about a[target=_blank]:not([rel~=noopener])', 0
  end
end
