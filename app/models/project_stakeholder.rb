class ProjectStakeholder < ActiveRecord::Base

  extend Cleaner

  belongs_to :project

  squished_fields :name

end
