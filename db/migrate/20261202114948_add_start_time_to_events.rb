class AddStartTimeToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :start_time, :time
  end
end
