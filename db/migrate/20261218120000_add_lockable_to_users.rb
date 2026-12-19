# Blocco temporaneo dell'account dopo troppi tentativi di login falliti (Devise :lockable).
# Sblocco solo a tempo (unlock_strategy :time): non serve la colonna unlock_token.
class AddLockableToUsers < ActiveRecord::Migration[4.2]
  def change
    add_column :users, :failed_attempts, :integer, :default => 0, :null => false
    add_column :users, :locked_at, :datetime
  end
end
