class RemoveTitleFromMedia < ActiveRecord::Migration[8.1]
  def change
    remove_column :media, :title, :string
  end
end
