require 'test_helper'

# Ordine archivistico delle segnature: ogni elenco è già nell'ordine atteso.
class ReferenceOrderTest < ActiveSupport::TestCase
  def assert_order(*references)
    [references.reverse, references.sort, references.rotate(references.size / 2)].each do |shuffled|
      ranks = ReferenceOrder.ranks(shuffled.map { |reference| [reference, reference, nil, nil] })
      assert_equal references, shuffled.sort_by { |reference| ranks[reference] }
      assert_equal references.size, ranks.values.uniq.size, "segnature diverse con lo stesso posto: #{ranks}"
    end
  end

  def assert_same(*references)
    ranks = ReferenceOrder.ranks(references.map { |reference| [reference, reference, nil, nil] })
    assert_equal 1, ranks.values.uniq.size, ranks.inspect
  end

  test "numeri" do
    assert_order '1', '2', '10', '100', '1000'
    assert_order '1.1', '1.2', '1.10', '2.1', '2.1.1', '2.1.2', '10.1'
    assert_order 'b. 1', 'b. 2', 'b. 99999999999999999999999'
  end

  test "bis, ter e lettere restano legati al loro numero" do
    assert_order '5/1', '5/2', '5 bis/1', '5 bis/2', '5 ter/1', '6/1'
    assert_order 'b. 5, fasc. 1', 'b. 5, fasc. 2', 'b. 5 bis, fasc. 1', 'b. 5 bis, fasc. 2', 'b. 6'
    assert_order '295', '295bis', '296'
    assert_order 'II 30', 'II 30 (bis)', 'II 31'
    assert_order 'IX', 'IXbis', 'X'
    assert_order '1 L', '2 L', '9 L', '10 S', '12 S'
    assert_order '5', '5a', '5b', '6'
    assert_order '1/a', '1/b', '2/a'
    assert_order 'b. 5 f. 2', 'b. 5 f. 10'
  end

  test "tipi di contenitore e abbreviazioni" do
    assert_order 'quad. 1', 'quaderno 2', 'quad. 3', 'Quaderno 10'
    assert_order 'b. 1, fasc. 1', 'b. 1, fasc. 2', 'b. 1, reg. 1', 'b. 1, registro 2', 'b. 1, reg. 10', 'b. 2',
                 'protocollo 1', 'prot. 2', 'reg. 1', 'reg.2', 'registro 3', 'Reg. 10'
    assert_order 'busta n. 1', 'busta 2', 'b. 3', 'buste 4-5', 'B. 6', 'busta N. 7', 'f. 2', 'fascicolo 1', 'filza 1', 'vol. 1', 'volume 2'
    assert_same 'b. 1', 'busta 001', 'busta n. 1', 'busta n° 1', 'B. 1', '1'
    assert_same 'b. 12, fasc. 3', '12.3', '12/3', 'busta 12 fascicolo 3'
  end

  test "numeri romani" do
    assert_order 'I.2', 'II.1', 'IV.1', 'V.1', 'IX.1', 'X.1', 'XXXIX.1', 'XL.1'
    assert_order 'I.1.1', 'I.1.2', 'I.1.10', 'I.2.1', 'V.7.9'
    assert_order 'V-1-01', 'V-1-02', 'XV-6-2', 'XV-6-20'
    assert_order 'b. 8, fasc. I', 'b. 8, fasc. II', 'b. 8, fasc. 9', 'b. 8, fasc. X'
    # romani e arabi senza tipo sono due serie
    assert_order '1 L', '9 L', '12 S', 'VIII 1', 'VIII 2'
  end

  test "lettere o numeri romani secondo le altre segnature del complesso" do
    assert_order 'A 1', 'B 1', 'C 1', 'C 2', 'D 1', 'E 1', 'I 1', 'V 1'
    assert_order 'I 1', 'V 1', 'X 1', 'L 1', 'C 1'
    assert_order 'C 1', 'D 1', 'L 1'
    assert_order 'F', 'F 1', 'F 2', 'F 10'
  end

  test "sigle e parole prima del numero, come nelle schede esistenti" do
    assert_order 'C.D. I-1-01', 'C.D. I-5-14', 'C.D. II-01', 'CD VI-04', 'C.D. VI-16', 'C.D. IX-1'
    assert_order 'Gonfaloniere IX, 1', 'Gonfaloniere IX; 42', 'GonfaloniereIX, 46', 'Gonfaloniere IX, 50', 'Gonfaloniere XI, 2'
    assert_order 'Contabilità XI, 9', 'Contabilità XI, 42', 'Contabilità XI, 42 bis', 'Contabilità XI, 61'
    assert_order 'XII Cens 1', 'XII Cens 9', 'XII Cens 16', 'XII Mov Pop 1'
    assert_order 'ECA 1', 'ECA-02', 'ECA 9', 'ECA 13', 'ECA/C 1', 'ECA/C  7', 'ECA/C 8'
    assert_order 'XIV-14', 'XIV-14ù', 'XIV-15'
  end

  test "testo non riconosciuto e segnature mancanti" do
    assert_order '1', '1 rosso', '1 verde', 'armadio', 'scaffale 2', 'scaffale 10'
    assert_equal({ 1 => nil, 2 => nil, 3 => 0, 4 => nil },
                 ReferenceOrder.ranks([[1, nil, nil, nil], [2, '', nil, nil], [3, '1', nil, nil], [4, ' - ', nil, nil]]))
  end

  test "i campi busta e fascicolo prevalgono sulla segnatura" do
    rows  = [[:a, 'b. 1', 1, 1], [:b, nil, 1, 2], [:c, '1.5', 1, nil], [:d, 'b. 1 bis, fasc. 1', 1, 1], [:e, 'IV.3', 2, nil], [:f, 'b. 3', nil, nil], [:g, nil, 10, 1]]
    ranks = ReferenceOrder.ranks(rows.reverse)
    assert_equal %i[a b c d e f g], rows.map(&:first).sort_by { |id| ranks[id] }
  end
end
