class UpdateQualifyToCreatorNames < ActiveRecord::Migration[4.2]
  def change
    CreatorName.connection.execute("UPDATE creator_names set qualifier='OT' where qualifier='AU'")
  end
end
