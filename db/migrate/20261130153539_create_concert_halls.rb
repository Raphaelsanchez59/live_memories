class CreateConcertHalls < ActiveRecord::Migration[8.1]
  def change
    create_table :concert_halls do |t|
      t.string :name
      t.string :address_street
      t.string :address_zip
      t.string :address_city
      t.string :address_country
      t.string :phone_number

      t.timestamps
    end
  end
end
