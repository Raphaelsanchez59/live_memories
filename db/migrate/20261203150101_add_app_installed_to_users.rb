class AddAppInstalledToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :app_installed, :boolean, default: false, null: false
  end
end
