require 'test_helper'

# Editor visuale (Quill) per descrizione e crediti del gruppo: la textarea resta il campo del form.
class GroupHtmlEditorTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo editor')
    @super = create_user('super_editor', @group => 'superadmin')
  end

  test "il form del gruppo carica l'editor sui campi HTML e salva l'HTML ricevuto" do
    login @super
    get "/groups/#{@group.id}/edit"
    assert_response :success
    assert_select 'textarea#group_description[data-html-editor]'
    assert_select 'textarea#group_credits[data-html-editor]'
    # stessi nomi dei link di archivista
    assert_select 'label[for=group_credits]', text: "Crediti dell'archivio"
    assert_select 'label[for=group_credits_link_caption]', text: 'Etichetta per il link ai crediti'
    assert_select 'script[src^="/javascripts/quill/quill.js"]'
    assert_select 'script[src^="/javascripts/html-editor.js"]'
    assert_select 'link[href^="/stylesheets/quill/quill.snow.css"]'

    html = '<h1>Storia</h1><p><strong>Fondo</strong> e <em>serie</em></p><ul><li>uno</li></ul>'
    patch "/groups/#{@group.id}", params: { group: { description: html, credits: '<p>Crediti</p>' } }
    assert_redirected_to '/groups'
    @group.reload
    assert_equal html, @group.description
    assert_equal '<p>Crediti</p>', @group.credits
  end

  test "l'editor non è caricato nelle altre pagine" do
    login @super
    get '/groups'
    assert_response :success
    assert_select 'script[src^="/javascripts/quill/quill.js"]', count: 0
  end
end
