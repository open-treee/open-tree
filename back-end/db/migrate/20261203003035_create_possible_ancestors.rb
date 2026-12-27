class CreatePossibleAncestors < ActiveRecord::Migration[7.1]
  def change
    create_table :possible_ancestors do |t|
      t.references :descendant, null: false, index: false, foreign_key: { to_table: :people, on_delete: :cascade }
      t.references :ancestor, null: false, foreign_key: { to_table: :people, on_delete: :cascade }
      t.timestamps

      t.index %i[descendant_id ancestor_id], unique: true
      t.check_constraint 'descendant_id <> ancestor_id', name: 'possible_ancestors_distinct_people'
    end
  end
end
