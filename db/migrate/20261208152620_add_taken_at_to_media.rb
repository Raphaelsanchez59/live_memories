class AddTakenAtToMedia < ActiveRecord::Migration[8.1]
  def change
    add_column :media, :taken_at, :datetime
  end
end
