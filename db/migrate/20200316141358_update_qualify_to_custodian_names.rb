class UpdateQualifyToCustodianNames < ActiveRecord::Migration[4.2]
  def change
    CustodianName.connection.execute("UPDATE custodian_names set qualifier='OT' where qualifier='AU'")
  end
end
