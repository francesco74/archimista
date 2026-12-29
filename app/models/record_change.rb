# Cronologia: una riga per ogni scheda, o parte di scheda, creata, modificata o eliminata.
# Chi, quando, cosa c'era prima e cosa c'è adesso. Vedi lib/record_history.rb.
#
# item: la scheda; part: la parte modificata (UnitEvent, RelUnitSource...), vuota se è la scheda stessa;
# details: { campo => [prima, dopo] }; request_id: raggruppa ciò che è stato salvato insieme.
class RecordChange < ActiveRecord::Base
  serialize :details, :coder => JSON

  LABELS = {
    'Fond' => %w[name], 'Unit' => %w[title], 'Source' => %w[short_title title], 'Project' => %w[name],
    'Heading' => %w[name], 'Anagraphic' => %w[name surname], 'Editor' => %w[first_name last_name],
    'Institution' => %w[name], 'DocumentForm' => %w[name]
  }.freeze

  class << self
    # item: record oppure [tipo, id]
    def log(item, event, details: nil, note: nil, part: nil, linked: nil)
      return if Current.history_paused
      type, id = item.is_a?(Array) ? item : [item.class.name, item.id]
      label, group_id = item.is_a?(Array) ? item_info(type, id) : describe(item)
      insert_all([common.merge(:item_type => type, :item_id => id, :item_label => label, :group_id => group_id,
                               :part_type => part&.class&.name, :part_label => linked ? item_info(*linked).first : part && part_label(part),
                               :event => event, :note => note && note.to_s[0, 255], :details => details.presence)])
    end

    # Molte schede dello stesso tipo in una volta. details: hash comune, oppure { id => hash }
    def log_many(type, ids, event, details: nil, note: nil)
      return if Current.history_paused
      ids.each_slice(500) do |slice|
        records = type.constantize.where(:id => slice).to_a
        groups  = type == 'Unit' ? Fond.where(:id => records.map(&:fond_id).uniq).pluck(:id, :group_id).to_h : nil
        rows = records.map do |record|
          common.merge(:item_type => type, :item_id => record.id, :item_label => label_of(record),
                       :group_id => groups ? groups[record.fond_id] : record.group_id, :part_type => nil, :part_label => nil,
                       :event => event, :note => note, :details => (details && details.key?(record.id) ? details[record.id] : details).presence)
        end
        insert_all(rows) if rows.any?
      end
    end

    def label_of(record)
      name = record.class.name
      text = if %w[Creator Custodian].include?(name)
        record.preferred_name.try(:name)
      else
        LABELS.fetch(name, []).filter_map { |column| record[column].presence }.then { |found| name == 'Source' ? found.first : found.join(' ') }
      end
      text.to_s.squish.presence&.slice(0, 255)
    end

    private

    def common
      user = Current.user
      { :user_id => user&.id, :user_name => user&.username, :request_id => Current.request_id || SecureRandom.uuid[0, 40],
        :created_at => Time.current }
    end

    # Titolo e gruppo della scheda di una parte: si leggono una volta sola per richiesta
    def item_info(type, id)
      owners = (Current.history_owners ||= {})
      return owners[[type, id]] if owners[[type, id]]
      record = type.constantize.find_by(:id => id)
      return [nil, nil] unless record
      info = describe(record)
      owners[[type, id]] = info if info.first
      info
    end

    def describe(record)
      Current.history_owners&.delete([record.class.name, record.id])
      group_id = record.is_a?(Unit) ? Fond.where(:id => record.fond_id).pick(:group_id) : record.group_id
      [label_of(record), group_id]
    end

    def part_label(part)
      (part.try(:title).presence || part.try(:asset_file_name)).to_s[0, 255].presence
    end
  end
end
