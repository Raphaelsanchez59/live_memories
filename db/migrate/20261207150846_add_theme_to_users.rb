class AddThemeToUsers < ActiveRecord::Migration[8.1]
  def change
    # Color theme chosen on the profile (User.themes). Existing users keep the original look.
    add_column :users, :theme, :string, default: "classic", null: false
  end
end
