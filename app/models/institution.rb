class Institution < ActiveRecord::Base
  include HasCompleteness

  extend Cleaner

  belongs_to :updater,  :class_name => "User", :foreign_key => "updated_by"
  has_many :institution_editors, -> { order(:edited_at) }, :dependent => :destroy

  has_one :import, :as => :importable, :dependent => :destroy

  belongs_to :group

  validates_presence_of :name

  squished_fields :name
  trimmed_fields :description, :note

  accepts_nested_attributes_for :institution_editors,
    :allow_destroy => true,
    :reject_if => Proc.new { |a| a['name'].blank? }

end


