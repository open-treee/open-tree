class CreateCoupleHierarchies < ActiveRecord::Migration[7.1]
  def change
    create_table :couple_hierarchies, id: false do |t|
      t.integer :ancestor_id, null: false
      t.integer :descendant_id, null: false
      t.integer :generations, null: false
    end

    add_index :couple_hierarchies, [:ancestor_id, :descendant_id, :generations],
      unique: true,
      name: "couple_anc_desc_idx"

    add_index :couple_hierarchies, [:descendant_id],
      name: "couple_desc_idx"
  end
end
