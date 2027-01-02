# frozen_string_literal: true

class CreateGodparentLinks < ActiveRecord::Migration[7.1]
  def change
    create_table :godparent_links do |t|
      t.references :person, null: false, foreign_key: { to_table: :people, on_delete: :cascade }
      t.references :godparent, foreign_key: { to_table: :people, on_delete: :nullify }
      t.string :name
      t.timestamps

      t.index %i[person_id godparent_id], unique: true, where: 'godparent_id IS NOT NULL',
                                         name: 'index_godparent_links_on_person_and_godparent'
      t.index %i[person_id name], unique: true, where: 'godparent_id IS NULL',
                                  name: 'index_godparent_links_on_person_and_name'
      t.check_constraint 'godparent_id IS NULL OR godparent_id <> person_id',
                         name: 'godparent_links_distinct_people'
      t.check_constraint "godparent_id IS NOT NULL OR (name IS NOT NULL AND name <> '')",
                         name: 'godparent_links_name_or_person'
    end
  end
end
