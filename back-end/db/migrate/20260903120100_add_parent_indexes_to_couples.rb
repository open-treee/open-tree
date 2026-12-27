class AddParentIndexesToCouples < ActiveRecord::Migration[7.1]
  def change
    add_index :couples, :man_parent_id
    add_index :couples, :woman_parent_id
  end
end
