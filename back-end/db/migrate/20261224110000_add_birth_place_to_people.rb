class AddBirthPlaceToPeople < ActiveRecord::Migration[7.1]
  def up
    add_column :people, :birth_place, :string
  end

  def down
    execute 'ALTER TABLE people DROP COLUMN birth_place'
  end
end
