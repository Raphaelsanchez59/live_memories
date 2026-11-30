class AddProfileToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :nickname, :string
    add_column :users, :address_street, :string
    add_column :users, :address_zip, :string
    add_column :users, :address_city, :string
    add_column :users, :address_country, :string
  end
end
