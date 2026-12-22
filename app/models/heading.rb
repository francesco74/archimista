class Heading < ActiveRecord::Base

  cattr_reader :per_page
  @@per_page = 100

  extend Cleaner

  belongs_to :updater,  :class_name => "User", :foreign_key => "updated_by"

  # Many-to-many associations (rel)

  has_many :rel_unit_headings, :autosave => true, :dependent => :destroy
  has_many :units, :through => :rel_unit_headings

  has_many :rel_fond_headings, :autosave => true, :dependent => :destroy
  has_many :fonds, :through => :rel_fond_headings

  belongs_to :group

  # Validations
  validates_presence_of :name
  validates_uniqueness_of :name, :scope => [:heading_type, :dates, :qualifier, :db_source, :group_id], :case_sensitive => false

  # Virtual attributes
  def full_string
    [ "[#{heading_type}] " + name, dates, qualifier ].
      delete_if { |fragment| fragment.blank? }.
      join(", ")
  end

  # alias_attribute vale solo per le colonne da Rails 7.2: full_string è un metodo
  def value
    full_string
  end

  # Callbacks
  squished_fields :name, :dates, :qualifier

  # Named scopes
  # OPTIMIZE: il metodo sembra inutilizzato.
  # Modificarlo in modo che venga usato da azione list o eliminarlo
  scope :autocomplete_list, -> (*term) {
    term = term.shift
    if term.present?
      conditions = ["LOWER(heading_type) LIKE :term
                      OR LOWER(name) LIKE :term
                      OR LOWER(dates) LIKE :term
                      OR LOWER(qualifier) LIKE :term",
        {:term => "%#{term}%"}]
      limit = 20
    else
      conditions = nil
      limit = nil
    end

    select("id, heading_type, name, dates, qualifier").
    where(conditions).
    order("heading_type, name, dates, qualifier").
    limit(limit)
  }

  scope :list, -> { select("headings.id, headings.heading_type, headings.name, headings.dates, headings.qualifier, group_id, groups.short_name").joins(:group) }

  def self.find_or_initialize(params)
    self.find_or_initialize_by(params)
  end
end

