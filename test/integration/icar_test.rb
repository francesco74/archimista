require 'test_helper'

# Export nel tracciato ICAR-import e reimport dello stesso file dalla pagina di import:
# i dati descrittivi principali devono tornare uguali.
class IcarTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @user  = create_user('autore_a', @group => 'author')
    @fond  = create_fond(@group, 'Fondo ICAR')
    @fond.update!(extent: 'Consistenza: 12 buste', length: 2.5)
    @unit = create_unit(@fond, 'Registro delle deliberazioni', extent: '3', physical_type: 'registro',
                        content: 'Contenuto del registro', reference_number: 'REG-1')
    @sub  = create_unit(@fond, 'Allegato', parent: @unit, extent: '1', physical_type: 'fascicolo')
  end

  def icar_xml(fond)
    view = ExporterView.new(Export.new.send(:views_path, 'icar-import'))
    view.render(file: 'icar-import.xml.builder', locals: { fond: fond })
  end

  def import_xml(xml)
    path = Rails.root.join('tmp', "icar-test-#{Process.pid}.xml")
    File.write(path, xml)
    login @user
    post '/imports', params: { import: { group_id: @group.id, data: Rack::Test::UploadedFile.new(path, 'text/xml') } }
    assert_response :redirect
    assert_match(/importato correttamente/, flash[:notice].to_s, flash.to_h.inspect)
    Fond.roots.where('id > ?', @sub_max_fond_id).order(:id).last
  ensure
    File.delete(path) if path && File.exist?(path)
  end

  def units_of(fond)
    Unit.where(fond_id: fond.subtree_ids).order(:ancestry_depth, :sequence_number).to_a
  end

  test "export e reimport ICAR conservano i dati principali" do
    @sub_max_fond_id = Fond.maximum(:id)
    imported = import_xml(icar_xml(@fond))
    assert imported, 'complesso importato'
    assert_equal 'Fondo ICAR', imported.name
    assert_equal 'Consistenza: 12 buste', imported.extent.to_s.squish
    assert_equal 2.5, imported.length.to_f

    original, copy = units_of(@fond), units_of(imported)
    assert_equal original.size, copy.size
    original.zip(copy).each do |a, b|
      %i[title extent physical_type content ancestry_depth].each do |attr|
        assert_equal a.send(attr).to_s.squish, b.send(attr).to_s.squish, "#{attr} di #{a.title}"
      end
    end
  end

  test "export ICAR: la formattazione Textile diventa EAD3 e torna Textile all'import" do
    content = "Lettera del _Corriere_ e *due allegati*:\n\n* prima carta\n* seconda carta\n\nVedi \"il catalogo\":https://example.org/cat."
    @unit.update!(content: content, arrangement_note: "Riordino _2024_")
    @fond.update!(description: "Fondo del _Comune_.\nSeconda riga", history: "# primo versamento\n# secondo versamento")
    xml = icar_xml(@fond)
    doc = Nokogiri::XML(xml)
    doc.remove_namespaces!
    scope = doc.xpath("//c//scopecontent").find { |n| n.text.include?('Corriere') }
    assert scope, 'scopecontent dell\'unità'
    assert_equal 'italic', scope.at_xpath('p/emph')['render']
    assert_equal %w[prima\ carta seconda\ carta], scope.xpath("list[@listtype='unordered']/item").map(&:text)
    assert_equal 'https://example.org/cat', scope.at_xpath('p/ref')['href']
    refute_includes scope.to_s, '_Corriere_'

    @sub_max_fond_id = Fond.maximum(:id)
    imported = import_xml(xml)
    unit = units_of(imported).find { |u| u.title == 'Registro delle deliberazioni' }
    assert_equal content, unit.content
    assert_equal "Riordino _2024_", unit.arrangement_note
    assert_equal "Fondo del _Comune_.\nSeconda riga", imported.description
    assert_equal "# primo versamento\n# secondo versamento", imported.history
  end

  test "import ICAR: blocchi physdescstructured vuoti (SC2) non sporcano consistenza e tipologia" do
    @sub_max_fond_id = Fond.maximum(:id)
    doc = Nokogiri::XML(icar_xml(@fond))
    did = doc.at_xpath("//*[local-name()='c'][.//*[local-name()='unittitle'][text()='Registro delle deliberazioni']]/*[local-name()='did']")
    assert did, 'unità nel file esportato'
    did.add_child('<physdescstructured physdescstructuredtype="materialtype" coverage="whole"><quantity/><unittype/></physdescstructured>')
    imported = import_xml(doc.to_xml)
    unit = units_of(imported).find { |u| u.title == 'Registro delle deliberazioni' }
    assert_equal '3', unit.extent
    assert_equal 'registro', unit.physical_type
  end
end
