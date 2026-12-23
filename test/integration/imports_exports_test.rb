require 'test_helper'

# Importazioni ed esportazioni: stessi moduli e parametri di prima, ma etichette collegate ai campi
# e niente id ripetuti (l'esportazione batch ne aveva molti uguali).
class ImportsExportsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond(@group, 'Fondo A')
    login create_user('autore_a', @group => 'author')
  end

  test "esportazione batch: ogni scelta ha la sua etichetta e invia i parametri di sempre" do
    get "/exports_batch"
    assert_response :success
    assert_select 'form[action="/exports_batch/icarimport"] select[name="fond_id"]#batch_icarimport'
    assert_select 'label[for="batch_icarimport"]'
    assert_select 'form[action="/exports_batch/aeffondsnoancestry"] select[name="fond_id[]"][multiple]'
    assert_select 'label[for="batch_aeffondsnoancestry"]'
    assert_select 'form[action="/exports_batch/aefallfondsnoancestry"] input[type=submit].btn-primary'
    # nessun progetto: messaggio al posto del modulo
    assert_select 'form[action="/exports_batch/aefallfonds"]', 0
    ids = css_select('[id]').map { |e| e['id'] }
    assert_equal ids.uniq, ids, "id ripetuti nella pagina"
  end

  test "esportazione: opzioni raggruppate e nota a lato" do
    get "/exports"
    assert_response :success
    assert_select 'fieldset.am-export-options legend', text: 'Opzioni'
    assert_select 'fieldset.am-export-options input#inc_ead'
    assert_select 'a.export-trigger-wait[target-id=?]', @fond.id.to_s, text: 'Fondo A'
    assert_select 'aside.am-note h2', text: 'Nota bene'
  end

  test "nuova importazione: il file ha un'etichetta e si può annullare" do
    get "/imports/new"
    assert_response :success
    assert_select 'form#import-wait.am-form' do
      assert_select 'label[for="import_data"]'
      assert_select 'input[type=file]#import_data'
      assert_select '.form-actions a[href="/imports"]'
    end
  end
end
