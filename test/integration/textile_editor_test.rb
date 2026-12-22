require 'test_helper'

# Editor visuale dei campi Textile: il dato resta Textile, l'editor si carica nelle pagine di modifica.
class TextileEditorTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo textile')
    @author = create_user('autore_textile', @group => 'author')
    @fond = create_fond(@group)
    @unit = create_unit(@fond, 'Lettere', content: "Lettera del _Corriere_:\n\n* prima carta", extent: "p. 1-25", note: "Vedi *anche* il fondo")
  end

  test "modifica dell'unità: editor caricato, campi Textile segnati" do
    login @author
    get "/units/#{@unit.id}/edit"
    assert_response :success
    assert_select 'script[src^="/javascripts/quill/quill.js"]'
    assert_select 'script[src^="/javascripts/textile-editor.js"]'
    %w[content arrangement_note related_materials physical_description preservation_note restoration note
       access_condition_note use_condition_note].each do |f|
      assert_select "textarea#unit_#{f}.textile", 1, "campo #{f}"
    end
  end

  test "albero dei complessi: editor caricato per il form via AJAX" do
    login @author
    get "/fonds/#{@fond.id}/treeview"
    assert_response :success
    assert_select 'script[src^="/javascripts/textile-editor.js"]'
  end

  test "l'editor non è caricato nelle pagine di sola lettura" do
    login @author
    get "/units/#{@unit.id}"
    assert_response :success
    assert_select 'script[src^="/javascripts/textile-editor.js"]', count: 0
  end

  test "scheda: Textile convertito, consistenza 'p. 1-25' intera, note formattate" do
    login @author
    get "/units/#{@unit.id}"
    assert_select '#unit_content em', 'Corriere'
    assert_select '#unit_content li', 'prima carta'
    assert_select '#extent', /p\. 1-25/
    assert_select 'td strong', 'anche'
  end
end
