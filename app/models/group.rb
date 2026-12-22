class Group < ActiveRecord::Base

  extend Cleaner

  # Da Rails 5 un callback che restituisce false non blocca più l'operazione: throw :abort.
  # Deve restare prima di has_many ... dependent: :destroy, che altrimenti svuota il gruppo.
  before_destroy :ensure_empty
  has_many :rel_user_groups, dependent: :destroy
  has_many :users, :through => :rel_user_groups

  has_many :carousel_images, :dependent => :destroy, :class_name => 'GroupCarouselImage', :foreign_key => "related_group_id"
  has_many :logo_images, :dependent => :destroy, :class_name => 'GroupLogoImage', :foreign_key => "related_group_id"

  validates_presence_of :name
  validates_uniqueness_of :name
  squished_fields :name

  validates_presence_of :short_name
  validates_length_of :short_name, :maximum => 30, :message => :too_long_value
  validates_uniqueness_of :short_name, :message => :not_unique_value
  validates_format_of :short_name, :with => /\A[a-zA-Z]([a-zA-Z0-9_-]*)\z/, :message => :illegal_format

  def ensure_empty
    throw :abort unless is_empty?
  end

  def is_empty?
    rel_user_groups.empty?
  end

  def self.filter(group=1)
    case group
    when 1 then
      self.order(:name).map{|g| [ g.name, g.id ] }
    else
      self.where("id = #{group}").order(:name).map {|g| [ g.name, g.id ] }
    end
  end

end

