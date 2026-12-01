class AddContentAndTitleToMedia < ActiveRecord::Migration[8.1]
  def change
    add_column :media, :content, :text
    add_column :media, :title, :string
  end
end
