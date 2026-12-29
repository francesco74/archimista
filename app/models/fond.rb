class Fond < ActiveRecord::Base
  include HasCompleteness

  
  # Modules

  extend Cleaner

  # Callbacks

  before_validation :compact_langs
  before_save :cache_depth # force ancestry_depth update during move operations

  # Associations and custom modules

  include TreeExt::Debug

  extend HasArchidate
  has_many_archidates

  has_ancestry :cache_depth => true

  # Provides the method Fond.save_a_tree(template) - with position and sequence_number
  extend TreeExt::Template
  tree_template_markers :level => '#', :name => '#', :fond_type => '@'

  extend TreeExt::ActsAsSequence
  acts_as_sequence  :external_node_name => 'title', :external_nodes_class => Unit

  list_scope_fields :ancestry
  acts_as_list :scope => list_scope

  belongs_to :updater,  :class_name => "User", :foreign_key => "updated_by"
  has_one :import, :as => :importable, :dependent => :destroy

  has_many :fond_names, :dependent => :destroy
  has_many :other_names, -> {where({:qualifier => 'O'})}, :class_name => 'FondName'

  has_many :fond_editors, -> {order(:edited_at)}, :dependent => :destroy
  has_many :fond_identifiers, :dependent => :destroy
  has_many :fond_langs, :dependent => :destroy
  has_many :fond_owners, :dependent => :destroy
  has_many :fond_urls, :dependent => :destroy

  has_many :units, -> {order("units.sequence_number")}, :dependent => :destroy

  # Prima di ogni altra cosa si cancellano in blocco le unità di tutto il ramo: una per una,
  # con la rinumerazione del fondo a ogni passo, un complesso grande richiedeva minuti.
  before_destroy :delete_subtree_units, :prepend => true

  # OPTIMIZE: disambiguare nome dell'associazione => descendant_units_of_root ???
  has_many :descendant_units, -> {readonly}, :class_name => "Unit", :foreign_key => :root_fond_id

  belongs_to :group

  def active_descendant_units_count
    Unit.joins(:fond).where({:fond_id => subtree_ids, :fonds => {:trashed => false}, :ancestry => nil}).count("id")
  end

  def active_descendant_units_count_children
#    Unit.joins(:fond).where({:fond_id => id, :fonds => {:trashed => false}, :ancestry => #nil}).count("id")
   Unit.joins(:fond).where({:fond_id => subtree_ids, :ancestry_depth =>0, :fonds => {:trashed => false}, :ancestry => nil}).count("id")
  end

  has_many :digital_objects, :as => :attachable, :dependent => :destroy

  # Many-to-many associations (rel)

  has_many :rel_custodian_fonds, :autosave => true, :dependent => :destroy
  has_many :custodians, :through => :rel_custodian_fonds

  has_many :rel_creator_fonds, :autosave => true, :dependent => :destroy
  has_many :creators, :through => :rel_creator_fonds

  has_many :rel_project_fonds, :autosave => true, :dependent => :destroy
  has_many :projects, :through => :rel_project_fonds

  has_many :rel_fond_document_forms, :autosave => true, :dependent => :destroy
  has_many :document_forms, -> {order("document_forms.name")}, :through => :rel_fond_document_forms

  has_many :rel_fond_sources, :autosave => true, :dependent => :destroy
  has_many :sources, :through => :rel_fond_sources

  has_many :rel_fond_headings, :autosave => true, :dependent => :destroy
  has_many :headings, :through => :rel_fond_headings

  # Nested attributes

  accepts_nested_attributes_for :fond_names,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['qualifier'].blank? || a['name'].blank? }

  accepts_nested_attributes_for :other_names,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['qualifier'].blank? || a['name'].blank? }

  accepts_nested_attributes_for :fond_editors,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['name'].blank? }

  accepts_nested_attributes_for :fond_identifiers,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['identifier'].blank? || a['identifier_source'].blank? }

  accepts_nested_attributes_for :fond_langs,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['code'].blank? }

  accepts_nested_attributes_for :fond_owners,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['owner'].blank? }

  accepts_nested_attributes_for :fond_urls,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['url'].blank? }

  accepts_nested_attributes_for :rel_creator_fonds,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['creator_id'].blank? }

  accepts_nested_attributes_for :rel_custodian_fonds,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['custodian_id'].blank? }

  accepts_nested_attributes_for :rel_project_fonds,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['project_id'].blank? }

  accepts_nested_attributes_for :rel_fond_document_forms,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['document_form_id'].blank? }

  accepts_nested_attributes_for :rel_fond_sources,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['source_id'].blank? }

  accepts_nested_attributes_for :rel_fond_headings,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['heading_id'].blank? }

  # Validations

  validates_presence_of :name
  validates_inclusion_of :fond_type, :in => Term.fond_types, :allow_blank => true
  validates_numericality_of :length, :allow_blank => true, :greater_than => 0
  validate :at_most_one_custodian

  # Callbacks

  blank_default :name
  remove_blank_other_names

  squished_fields :name
  trimmed_fields :fond_type,
    :abstract,
    :description,
    :history,
    :arrangement_note,
    :related_materials,
    :access_condition_note,
    :use_condition_note,
    :preservation_note,
    :note

  # Scopes
   scope :list, -> {select("fonds.id, fonds.name, units_count, fond_type, fonds.updated_at, fonds.published, fonds.completeness, db_source, group_id, groups.short_name").joins(:group).includes(:preferred_event)}

  scope :default_order, -> {order("fonds.name")}

  scope :search, ->(q) {
    conditions = ["LOWER(fonds.name) LIKE :q", {:q => "%#{q.downcase.squish}%"}] if q.present?
    where(conditions)
  }

  scope :unassigned_to_custodian, ->(*args) {
    opts      = args.shift
    custodian = opts.respond_to?(:'[]') && opts[:unless]

    conditions = if custodian && custodian.id
      ["rel_custodian_fonds.fond_id IS NULL OR rel_custodian_fonds.custodian_id = ?", custodian.id]
    else
      "rel_custodian_fonds.fond_id IS NULL"
    end
    joins("LEFT OUTER JOIN rel_custodian_fonds ON fonds.id = rel_custodian_fonds.fond_id").where(conditions)
  }

  # Virtual attributes

  def active?
    !trashed
  end

  def excluded_creator_ids
    creator_ids || root.creator_ids
  end

  # OPTIMIZE: rinominare in display_name_with_date (usato da relations)
  def name_with_preferred_date
    return unless name.present?
    preferred_event ? "#{h name} (#{preferred_event.full_display_date})" : name
  end

  alias_attribute :display_name, :name
  # alias_attribute vale solo per le colonne da Rails 7.2: name_with_preferred_date è un metodo
  def value
    name_with_preferred_date
  end

  def sorted_rel_creator_fonds
    rel_creator_fonds.includes({:creator => [:preferred_name, :preferred_event]}).sort_by{|rel| rel.creator.try(:preferred_name).try(:name) || 'zz'}
  end

  def sorted_rel_custodian_fonds
    rel_custodian_fonds.includes({:custodian => :preferred_name}).sort_by{|rel| rel.custodian.try(:preferred_name).try(:name) || 'zz'}
  end

  def sorted_rel_project_fonds
    rel_project_fonds.includes(:project).sort_by{|rel| rel.project.try(:name) || 'zz'}
  end

  def sorted_rel_fond_document_forms
    rel_fond_document_forms.includes(:document_form).sort_by{|rel| rel.document_form.try(:name) || 'zz'}
  end

  def sorted_rel_fond_sources
    rel_fond_sources.includes(:source).sort_by{|rel| rel.source.try(:short_title) || 'zz'}
  end

  def sorted_rel_fond_headings
    rel_fond_headings.includes(:heading).sort_by{|rel| rel.heading.try(:name) || 'zz'}
  end

  # Grid support: bulk creation of units

  attr_accessor :go_to_unit

  # Methods

  def has_subunits?
    Unit.exists?(["root_fond_id = ? AND ancestry_depth > 0", id])
  end

  def path_items(depth=0)
    path.from_depth(depth).select("id, name, ancestry")
  end

  def update_deletable_status
    if import
      import.deletable = false
      import.save!
    end
  end

  private

  def delete_subtree_units
    units_to_delete = Unit.where(:fond_id => subtree_ids)
    count = units_to_delete.count
    RecordChange.log(self, 'bulk_delete', :note => "Eliminate #{count} unità insieme al complesso") if count.positive?
    numbered        = units_to_delete.where.not(:sequence_number => nil).exists?
    Unit.delete_with_dependents(units_to_delete.pluck(:id))
    UnitReorder.where(:fond_id => subtree_ids).delete_all
    root.update_full_external_sequence if numbered && !is_root?
  end

  def compact_langs
    fond_langs.to_a.delete_if do |i|
      fond_langs.take(fond_langs.index(i)).any?{|e| e.code == i.code}
    end
  end

  def at_most_one_custodian
    # Warning: rel_custodian_fonds.count would return only the persisted records,
    # while rel_custodian_fonds.size makes the same query (SELECT COUNT) but
    # returns both new records and persisted records.
    # rel_custodian_fonds.length is not a proper solution because make a
    # SELECT * and computes the size on the resulting array
    rel_custodian_fonds_size = rel_custodian_fonds.size - rel_custodian_fonds.select{|rec| rec.marked_for_destruction?}.size
    errors.add(:base, :at_most_one_custodian) if rel_custodian_fonds_size > 1
  end

end

