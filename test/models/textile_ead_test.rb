require 'test_helper'

# Testi Textile delle schede negli export EAD3 e ritorno all'import (TextileEad).
class TextileEadTest < ActiveSupport::TestCase
  def ead(text)
    TextileEad.to_ead(text)
  end

  def back(xml)
    TextileEad.textile(Nokogiri::XML("<scopecontent>#{xml}</scopecontent>").root)
  end

  test "paragrafi, a capo, corsivo, grassetto e collegamenti" do
    text = "Lettera del _Corriere_ e *due allegati*, vedi \"il sito\":https://example.org/a.\nSeconda riga\n\nAltro paragrafo"
    xml = ead(text)
    assert_equal '<p>Lettera del <emph render="italic">Corriere</emph> e <emph render="bold">due allegati</emph>, ' \
                 'vedi <ref href="https://example.org/a">il sito</ref>.<lb/>Seconda riga</p><p>Altro paragrafo</p>', xml
    assert_equal text, back(xml)
  end

  test "elenchi puntati e numerati" do
    text = "Contiene:\n\n* prima carta\n* seconda _carta_\n\n# uno\n# due"
    xml = ead(text)
    assert_equal '<p>Contiene:</p><list listtype="unordered"><item>prima carta</item><item>seconda <emph render="italic">carta</emph></item></list>' \
                 '<list listtype="ordered" numeration="arabic"><item>uno</item><item>due</item></list>', xml
    assert_equal text, back(xml)
  end

  test "annidamento e simboli che non sono formattazione" do
    assert_equal '<p><emph render="italic">Atti <emph render="bold">notarili</emph></emph></p>', ead('_Atti *notarili*_')
    # nomi_di_file, 2*3, "p. 1" (non è una firma di blocco) e caratteri da escapare restano testo
    text = 'p. 1-25; file nome_di_file.jpg, 2*3*4 & <b>'
    assert_equal '<p>p. 1-25; file nome_di_file.jpg, 2*3*4 &amp; &lt;b&gt;</p>', ead(text)
    assert_equal text, back(ead(text))
  end

  test "testo vuoto e testo senza elementi (file delle versioni precedenti)" do
    assert_equal '<p></p>', ead('')
    assert_equal "Riga uno\nriga due con _simboli_", back("<p>Riga uno\nriga due con _simboli_</p>")
  end

  test "testo semplice per gli elementi che non ammettono formattazione" do
    assert_equal "Legatura in pergamena ok\ncarte sciolte\nvedi sito (https://example.org)",
                 TextileEad.plain("Legatura in _pergamena_ ok\n* carte sciolte\n\"vedi sito\":https://example.org")
    assert_nil TextileEad.plain(nil)
  end
end
