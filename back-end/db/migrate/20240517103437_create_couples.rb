class CreateCouples < ActiveRecord::Migration[7.1]
  def change
    create_table :couples do |t|
      t.string :man_first_name
      t.boolean :is_man_native_child
      t.boolean :is_woman_native_child
      t.string :woman_first_name
      t.integer :parent_id

      t.timestamps
    end
  end
end
