class DocumentForm < ActiveRecord::Base
  include HasCompleteness

  extend Cleaner

  belongs_to :updater,  :class_name => "User", :foreign_key => "updated_by"

  has_many :document_form_editors, -> { order(:edited_at) }, :dependent => :destroy
  has_many :rel_fond_document_forms, :dependent => :destroy

  belongs_to :group

  accepts_nested_attributes_for :document_form_editors,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['name'].blank? }

  # Validations

  validates_presence_of :name

  # Callbacks

  squished_fields :name
  trimmed_fields  :description, :note

  # Named scopes
  # FIXME: copia / incolla last minute. Gli scopes utili a relations andranno tutti rivisti

   scope :autocomplete_list, ->(term) {
     select("id, name, name AS value").
     where(["LOWER(name) LIKE ?", "%#{if term.nil? then "" else term.downcase.squish end}%"]).
     order("name ASC").
     limit(10)
   }

  scope :list, -> { select("document_forms.id, document_forms.name, document_forms.updated_at, document_forms.completeness, group_id, groups.short_name").joins(:group) }

end

