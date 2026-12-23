require 'test_helper'

# Scheda e importazione CSV di lemmi e anagrafiche: titolo, dati in elenco, modulo con
# etichette collegate ai campi e spiegazione del formato prima del modulo.
class HeadingsPagesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @user  = create_user('autore_a', @group => 'author')
  end

  test "scheda del lemma: tipologia, dati e pulsante di modifica" do
    login @user
    heading = Heading.create!(heading_type: 'Persona', name: 'Rossi, Mario', dates: '1850-1920', group_id: @group.id)
    get "/headings/#{heading.id}"
    assert_response :success
    assert_select 'nav.am-breadcrumb li[aria-current=page]', text: 'Rossi, Mario'
    assert_select 'h2.am-record-title .am-type-badge', text: 'Persona'
    assert_select '.am-record-facts dd', text: '1850-1920'
    assert_select "a.btn[href=?]", "/headings/#{heading.id}/edit"
    assert_select 'p', text: 'Nessuna unità collegata a questo lemma.'
    assert_select '#content .span12 [style]', 0
  end

  test "scheda dell'anagrafica" do
    login create_user('admin_a', @group => 'admin')
    anagraphic = Anagraphic.new(name: 'Mario', surname: 'Rossi', start_date_place: 'Lucca', group_id: @group.id)
    anagraphic.save!(validate: false)
    get "/anagraphics/#{anagraphic.id}"
    assert_response :success
    assert_select 'h2.am-record-title', text: /Mario\s+Rossi/
    assert_select '.am-record-facts dd', text: 'Lucca'
    assert_select "a.btn[href=?]", "/anagraphics/#{anagraphic.id}/edit"
  end

  test "importazione CSV dei lemmi: formato spiegato e file con etichetta" do
    login @user
    get "/headings/import_csv"
    assert_response :success
    assert_select 'aside.am-note pre.am-csv-sample'
    assert_select 'form.am-form[action="/headings/preview_csv"]' do
      assert_select 'label[for="upload_csv"]'
      assert_select 'input[type=file]#upload_csv[accept*=".csv"]'
      assert_select 'a.btn[href="/headings"]'
    end
    assert_select '#content .span12 [style]', 0
  end

  test "importazione CSV, utente con più gruppi: l'etichetta del gruppo punta alla scelta" do
    login @user
    other = create_group('Gruppo B')
    RelUserGroup.create!(user_id: @user.id, group_id: other.id, role: 'author')
    %w[headings anagraphics].each do |kind|
      get "/#{kind}/import_csv"
      assert_response :success
      field = "#{kind.singularize}_group_id"
      assert_select "label[for=?]", field
      assert_select "select##{field}"
    end
  end
end
