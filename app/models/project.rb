class Project < ActiveRecord::Base
  include HasCompleteness
  # Modules

  extend Cleaner

  # Associations
  belongs_to :updater,  :class_name => "User", :foreign_key => "updated_by"
  has_one :import, :as => :importable, :dependent => :destroy

  has_many  :project_urls, :dependent => :destroy
  has_many  :project_managers, :dependent => :destroy
  has_many  :project_stakeholders, :dependent => :destroy

  belongs_to :group

  # Many-to-many associations (rel)

  has_many :rel_project_fonds, :dependent => :destroy, :autosave => true
  has_many :fonds, -> { order("fonds.name").includes(:preferred_event) }, :through => :rel_project_fonds

  # Nested attributes

  accepts_nested_attributes_for :project_urls,
                                :allow_destroy => true,
                                :reject_if => proc { |a| a['url'].blank? }

  accepts_nested_attributes_for :project_managers,
                                :allow_destroy => true,
                                :reject_if => proc { |a| a['name'].blank? }

  accepts_nested_attributes_for :project_stakeholders,
                                :allow_destroy => true,
                                :reject_if => proc { |a| a['name'].blank? }

  accepts_nested_attributes_for :rel_project_fonds,
                                :allow_destroy => true,
                                :reject_if => Proc.new { |a| a['fond_id'].blank? }

  # Named scopes

  scope :autocomplete_list, ->(term) {
    select("id, name, name AS value").
    where(["LOWER(name) LIKE ?", "%#{if term.nil? then "" else term.downcase.squish end}%"]).
    order("name ASC").
    limit(10)
  }

  scope :search, ->(q, qpt, qps) {
    sql_stmt = ""
    params_hash = {}
    if q.present?
      if (sql_stmt != "") then sql_stmt = sql_stmt + " AND " end
      sql_stmt = sql_stmt + "LOWER(name) LIKE :q"
      params_hash[:q] = "%#{q.downcase.squish}%"
    end
    if qpt.present?
      if (sql_stmt != "") then sql_stmt = sql_stmt + " AND " end
      sql_stmt = sql_stmt + "project_type = :qpt"
      params_hash[:qpt] = "#{qpt}"
    end
    if qps.present?
      if (sql_stmt != "") then sql_stmt = sql_stmt + " AND " end
      sql_stmt = sql_stmt + "status = :qps"
      params_hash[:qps] = "#{qps}"
    end
    # Rails 8: where("", {}) produce "WHERE " vuoto (errore SQL) invece di essere ignorato
    sql_stmt.empty? ? all : where(sql_stmt, params_hash)
  }

  scope :export_list, -> { select("projects.id, projects.name, projects.updated_at, count(projects.id) AS num").joins([:fonds]).group("projects.id").order("projects.name") }

  # Callbacks

  squished_fields :name
  trimmed_fields :description, :note

  # Validations

  validates_presence_of :name
  validate :end_year_greater_than_start_year

  # Virtual attributes
  alias_attribute :display_name, :name
  
  public

  def display_date
    if start_year == end_year
      "#{start_year.to_s}"
    else
      "#{start_year.to_s}-#{end_year.to_s}"
    end
  end

  # TODO: dry
  def sorted_rel_project_fonds
    rel_project_fonds.includes(:fond).sort_by{|rel| rel.fond.try(:name) || 'zz'}
  end

  private

  # Gli anni non sono obbligatori: il confronto vale solo se ci sono entrambi
  # (prima un anno mancante faceva fallire il salvataggio con NoMethodError su nil).
  def end_year_greater_than_start_year
    return if start_year.blank? || end_year.blank?
    unless self.end_year >= self.start_year
      errors.add(:start_year, "should be prior to the end date")
      errors.add(:end_year, "should be greater than end date")
    end
  end

end

