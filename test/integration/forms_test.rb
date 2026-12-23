require 'test_helper'

# Moduli delle schede: azioni delle relazioni utilizzabili da tastiera, senza stili in linea.
class FormsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    login create_user('autore_a', @group => 'author')
  end

  test "progetto: con poche schede da collegare, Aggiungi è un pulsante raggiungibile da tastiera" do
    project = Project.create!(name: 'Progetto A', group: @group, start_year: 2020, end_year: 2021)
    get "/projects/#{project.id}/edit"
    assert_response :success
    assert_select 'table.suggested-list:not([style]) .item-action-add-suggested[role=button][tabindex="0"]', text: 'Aggiungi'
    assert_select '.item-action-add-suggested[style]', 0
    assert_select '.ui-icon-search', 0
  end
end
