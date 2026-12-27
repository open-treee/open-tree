# frozen_string_literal: true

# T1 of docs/epics/multiple-spouses.md: people become their own records.
# The old man_*/woman_* columns on couples stay until the data is moved (T2) and checked (T7).
class CreatePeople < ActiveRecord::Migration[7.1]
  def change
    create_table :people do |t|
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: { unique: true }
      t.string :first_name
      t.string :last_name
      t.string :maiden_name
      t.string :gender
      t.string :birth_date
      t.string :end_date
      t.datetime :deleted_at
      t.references :father, foreign_key: { to_table: :people, on_delete: :nullify }
      t.references :mother, foreign_key: { to_table: :people, on_delete: :nullify }
      t.timestamps

      t.check_constraint "gender IN ('male', 'female')", name: 'people_gender_check'
      t.check_constraint 'father_id <> id AND mother_id <> id', name: 'people_not_own_parent'
      t.check_constraint 'father_id <> mother_id', name: 'people_distinct_parents'
    end

    change_table :couples, bulk: true do |t|
      t.references :man, index: false, foreign_key: { to_table: :people, on_delete: :nullify }
      t.references :woman, foreign_key: { to_table: :people, on_delete: :nullify }
      # Where this relationship sits among each partner's own relationships; one shared number cannot work.
      t.integer :man_position
      t.integer :woman_position
      t.string :start_date
      t.string :end_date
      t.index %i[man_id woman_id], unique: true
    end
    add_check_constraint :couples, 'man_id <> woman_id', name: 'couples_distinct_partners'
  end
end
