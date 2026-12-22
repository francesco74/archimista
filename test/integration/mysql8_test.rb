require 'test_helper'

# MySQL 8: parole riservate nelle query scritte a mano e codifica utf8mb4.
# - "rank" (tmp_ordered_nodes): senza apici inversi l'INSERT era un errore di sintassi.
# - "groups" (ordinamento per gruppo negli elenchi): MySQL 8.4 lo accetta come prefisso di
#   colonna (groups.short_name), il test resta a garanzia.
class Mysql8Test < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond = create_fond(@group, 'Archivio')
    @fond.update_column(:sequence_number, 1)
    @units = %w[Terzo Primo Secondo].map { |t| create_unit(@fond, t, reference_number: t) }
  end

  test "elenchi ordinati per gruppo" do
    login create_user('super', @group => 'superadmin')
    %w[/fonds /creators /custodians /headings /anagraphics /document_forms].each do |path|
      get path, params: { sort: 'groups.short_name', direction: 'desc' }
      assert_response :success, path
    end
  end

  test "rinumerazione delle unità (tabella tmp_ordered_nodes, colonna rank)" do
    @fond.rebuild_external_sequence
    @fond.rebuild_external_sequence_by("reference_number")
    assert_equal %w[Primo Secondo Terzo], Unit.where(fond_id: @fond.id).order(:position).pluck(:title)
  end

  # utf8mb4 (migrazione ConvertToUtf8mb4): caratteri di 4 byte salvati senza errori, confronti
  # che non distinguono maiuscole e accenti come con utf8_unicode_ci
  test "emoji e caratteri rari nelle schede" do
    unit = create_unit(@fond, "Carteggio 📜 della città", content: "Sigillo 𠜎 e note ✉️")
    unit.reload
    assert_equal "Carteggio 📜 della città", unit.title
    assert_equal "Sigillo 𠜎 e note ✉️", unit.content
    assert_equal [unit.id], Unit.where("title LIKE ?", "%della CITTA%").pluck(:id)
  end

  test "tutte le tabelle in utf8mb4_unicode_ci" do
    conn = ActiveRecord::Base.connection
    others = conn.select_rows(<<~SQL)
      SELECT TABLE_NAME, TABLE_COLLATION FROM information_schema.TABLES
      WHERE TABLE_SCHEMA = DATABASE() AND TABLE_COLLATION <> 'utf8mb4_unicode_ci'
    SQL
    assert_empty others
  end
end
