# frozen_string_literal: true

class AddPersonToAuthors < ActiveRecord::Migration[7.1]
  def up
    execute 'ALTER TABLE authors ADD COLUMN person_id integer REFERENCES people(id) ON DELETE SET NULL'
    add_index :authors, :person_id
  end

  def down
    remove_index :authors, :person_id
    execute 'ALTER TABLE authors DROP COLUMN person_id'
  end
end
