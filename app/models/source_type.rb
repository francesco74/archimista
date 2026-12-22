class SourceType < ActiveRecord::Base

  has_many :sources, :foreign_key => :source_type_code

  scope :roots, -> { order("position").where({ :parent_code => nil }) }
  scope :subtypes_of, ->(parent_code) {
    where({ :parent_code => parent_code }).
    order("position")
  }

end

