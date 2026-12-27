class AddDualParentIdsToCouples < ActiveRecord::Migration[7.1]
  def up
    add_column :couples, :man_parent_id, :integer
    add_column :couples, :woman_parent_id, :integer

    execute <<~SQL
      UPDATE couples
      SET man_parent_id = CASE
        WHEN parent_id IS NOT NULL AND (is_man_native_child = true OR is_woman_native_child IS DISTINCT FROM true) THEN parent_id
        ELSE man_parent_id
      END,
      woman_parent_id = CASE
        WHEN parent_id IS NOT NULL AND is_woman_native_child = true THEN parent_id
        ELSE woman_parent_id
      END
    SQL

    remove_column :couples, :parent_id, :integer
  end

  def down
    add_column :couples, :parent_id, :integer

    execute <<~SQL
      UPDATE couples
      SET parent_id = COALESCE(man_parent_id, woman_parent_id)
    SQL

    remove_column :couples, :man_parent_id, :integer
    remove_column :couples, :woman_parent_id, :integer
  end
end
