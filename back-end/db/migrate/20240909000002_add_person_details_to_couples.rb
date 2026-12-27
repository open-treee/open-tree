class AddPersonDetailsToCouples < ActiveRecord::Migration[7.1]
  def change
    add_column :couples, :man_last_name, :string
    add_column :couples, :woman_last_name, :string
    add_column :couples, :man_birth_date, :string
    add_column :couples, :woman_birth_date, :string
    add_column :couples, :man_end_date, :string
    add_column :couples, :woman_end_date, :string
  end
end
