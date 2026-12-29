# Cronologia delle modifiche: tutte (Strumenti > Cronologia) o di una scheda (item_type, item_id).
# Si vedono solo le modifiche alle schede dei propri gruppi.
class RecordChangesController < ApplicationController
  PER_PAGE = 50

  def index
    scope = RecordChange.all
    scope = scope.where(:group_id => group_roles.keys) unless superadmin_user?
    @users = scope.where.not(:user_id => nil).distinct.pluck(:user_id, :user_name).to_h.sort_by { |_, name| name.to_s.downcase }

    if RecordHistory::ITEMS.include?(params[:item_type])
      scope = scope.where(:item_type => params[:item_type])
      if params[:item_id].to_s.match?(/\A\d+\z/)
        scope = scope.where(:item_id => params[:item_id])
        @item = params[:item_type].constantize.find_by(:id => params[:item_id])
        @item_label = scope.where.not(:item_label => nil).order(:id => :desc).pick(:item_label)
        @single = true
      end
    end
    scope = scope.where(:user_id => params[:user_id].to_i) if params[:user_id].present?
    from, to = day(params[:from]), day(params[:to])
    scope = scope.where("record_changes.created_at >= ?", from.beginning_of_day) if from
    scope = scope.where("record_changes.created_at <= ?", to.end_of_day) if to

    @changes = scope.order(:id => :desc).paginate(:page => [params[:page].to_i, 1].max, :per_page => PER_PAGE)
    # ciò che è stato salvato insieme si legge insieme, prima la scheda e poi le sue parti
    @entries = @changes.group_by { |change| [change.request_id, change.item_type, change.item_id] }.values.
      map { |rows| rows.sort_by { |change| [change.part_type ? 1 : 0, change.id] } }
    @existing = @entries.map(&:first).group_by(&:item_type).to_h do |type, rows|
      [type, type.constantize.where(:id => rows.map(&:item_id)).index_by(&:id)]
    end
  end

  private

  def day(value)
    Date.iso8601(value.to_s)
  rescue Date::Error
    nil
  end
end
