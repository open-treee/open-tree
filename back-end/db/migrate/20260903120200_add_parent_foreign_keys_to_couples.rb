class AddParentForeignKeysToCouples < ActiveRecord::Migration[7.1]
  def up
    execute <<~SQL
      UPDATE couples AS c
      SET man_parent_id = NULL
      WHERE c.man_parent_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM couples AS p WHERE p.id = c.man_parent_id)
    SQL

    execute <<~SQL
      UPDATE couples AS c
      SET woman_parent_id = NULL
      WHERE c.woman_parent_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM couples AS p WHERE p.id = c.woman_parent_id)
    SQL

    add_foreign_key :couples, :couples, column: :man_parent_id, on_delete: :nullify
    add_foreign_key :couples, :couples, column: :woman_parent_id, on_delete: :nullify
  end

  def down
    remove_foreign_key :couples, column: :man_parent_id
    remove_foreign_key :couples, column: :woman_parent_id
  end
end
