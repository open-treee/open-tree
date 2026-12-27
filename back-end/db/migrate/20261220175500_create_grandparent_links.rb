class CreateGrandparentLinks < ActiveRecord::Migration[7.1]
  def change
    create_table :grandparent_links do |t|
      t.references :grandparent, null: false, index: false, foreign_key: { to_table: :people, on_delete: :cascade }
      t.references :grandchild, null: false, foreign_key: { to_table: :people, on_delete: :cascade }
      t.timestamps

      t.index %i[grandparent_id grandchild_id], unique: true
      t.check_constraint 'grandparent_id <> grandchild_id', name: 'grandparent_links_distinct_people'
    end
  end
end
