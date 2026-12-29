require 'test_helper'

# Import CSV delle voci d'indice: la conferma legge solo il file caricato nell'anteprima dalla
# stessa sessione (prima un campo nascosto indicava qualsiasi file del server).
class CsvImportTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @user  = create_user('autore_a', @group => 'author')
    login @user
    @csv = Rails.root.join('tmp', "voci-#{Process.pid}.csv")
    File.write(@csv, "tipo;nome;date;qualifica\nPersona;Rossi Mario;1900;notaio\n")
  end

  teardown { File.delete(@csv) if File.exist?(@csv) }

  def preview
    post '/headings/preview_csv', params: { upload: { csv: Rack::Test::UploadedFile.new(@csv, 'text/csv') } }
    assert_response :success
    response.body[/name="csv_token"[^>]*value="(\h{32})"/, 1] || response.body[/value="(\h{32})"[^>]*name="csv_token"/, 1]
  end

  test "anteprima e conferma importano il file caricato, poi il file temporaneo sparisce" do
    token = preview
    assert token, 'token del file nella pagina di anteprima'
    assert_difference -> { Heading.where(name: 'Rossi Mario').count }, 1 do
      post '/headings/save_csv', params: { csv_token: token }
    end
    assert_not File.exist?(ApplicationController::CSV_IMPORT_DIR.join("#{token}.csv"))
  end

  test "la conferma non legge file indicati dalla richiesta" do
    File.write(Rails.root.join('tmp', 'segreto.csv'), "tipo;nome;date;qualifica\nX;Segreto;;\n")
    assert_no_difference -> { Heading.count } do
      post '/headings/save_csv', params: { filename: Rails.root.join('tmp', 'segreto.csv').to_s }
      post '/headings/save_csv', params: { csv_token: '../../../etc/passwd' }
      post '/headings/save_csv', params: { csv_token: 'a' * 32 }
    end
  ensure
    File.delete(Rails.root.join('tmp', 'segreto.csv')) rescue nil
  end

  test "il file caricato da un altro utente non si importa" do
    token = preview
    reset!
    login create_user('autore_b', @group => 'author')
    assert_no_difference -> { Heading.count } do
      post '/headings/save_csv', params: { csv_token: token }
    end
  end

  def preview_anagraphics(text)
    File.write(@csv, text)
    post '/anagraphics/preview_csv', params: { upload: { csv: Rack::Test::UploadedFile.new(@csv, 'text/csv') } }
    assert_response :success
    css_select('input[name=csv_token]').first['value']
  end

  test "anagrafiche: anteprima in due tabelle, poi importazione con gli identificativi" do
    reset!
    login create_user('admin_a', @group => 'admin')
    token = preview_anagraphics("n;nome;cognome;luogo;data;luogo;data\n1;Mario;Rossi;Lucca;1900-05-01;Pisa;1950-06-02\n2;Anna;Bianchi;;;;\n\nn;id;qualifica\n1;RSSMRA;CF\n")
    assert_select 'form.am-csv-confirm input[type=submit]'
    assert_select '#csv-anagraphics tbody tr', 2
    assert_select '#csv-identifiers tbody tr', 1
    assert_select '#csv-identifiers tbody td', text: 'RSSMRA'
    assert_difference -> { Anagraphic.count }, 2 do
      post '/anagraphics/save_csv', params: { csv_token: token }
    end
    mario = Anagraphic.find_by!(surname: 'Rossi')
    assert_equal %w[Lucca 1900-05-01], [mario.start_date_place, mario.start_date.to_s]
    assert_equal ['RSSMRA'], mario.anag_identifiers.map(&:identifier)
  end

  test "anagrafiche senza la tabella degli identificativi" do
    reset!
    login create_user('admin_a', @group => 'admin')
    token = preview_anagraphics("n;nome;cognome;luogo;data;luogo;data\n1;Mario;Rossi;Lucca;1900-05-01;Pisa;1950-06-02\n")
    assert_select '#csv-identifiers', 0
    assert_difference -> { Anagraphic.count }, 1 do
      post '/anagraphics/save_csv', params: { csv_token: token }
    end
  end
end
