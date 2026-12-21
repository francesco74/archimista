require 'test_helper'

# Parole riservate da MySQL 8 nelle query scritte a mano.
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
end
