class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.date :date
      t.references :concert_hall, null: false, foreign_key: true

      t.timestamps
    end
  end
end
