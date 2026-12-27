class ChangeCoupleParentIdsToBigint < ActiveRecord::Migration[7.1]
  def up
    change_column :couples, :man_parent_id, :bigint
    change_column :couples, :woman_parent_id, :bigint
  end

  def down
    change_column :couples, :man_parent_id, :integer
    change_column :couples, :woman_parent_id, :integer
  end
end
