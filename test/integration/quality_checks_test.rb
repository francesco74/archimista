require 'test_helper'

# Controllo qualità del soggetto produttore: la pagina non va più in errore e
# "modifica" porta alla scheda del soggetto (prima alla fonte con lo stesso id).
class QualityChecksTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    login create_user('autore_a', @group => 'author')
  end

  test "soggetto produttore: la pagina si apre e modifica porta alla scheda" do
    creator = Creator.create!(group: @group, creator_type: 'C',
                              preferred_name_attributes: { name: 'Comune di prova', preferred: true, qualifier: 'A' })
    get "/quality_checks/#{creator.id}/creator"
    assert_response :success
    assert_select 'a[href=?]', "/creators/#{creator.id}/edit", text: 'modifica'
  end
end
