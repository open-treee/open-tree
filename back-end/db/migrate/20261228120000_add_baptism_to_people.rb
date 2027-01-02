# frozen_string_literal: true

class AddBaptismToPeople < ActiveRecord::Migration[7.1]
  def up
    add_column :people, :baptism_date, :string
    add_column :people, :baptism_place, :string
  end

  def down
    execute 'ALTER TABLE people DROP COLUMN baptism_date'
    execute 'ALTER TABLE people DROP COLUMN baptism_place'
  end
end
