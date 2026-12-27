class CreatePendingPeople < ActiveRecord::Migration[7.1]
  def change
    create_table :pending_people do |t|
      t.string :instagram_url, null: false
      t.string :first_name
      t.string :last_name, null: false
      t.string :gender
      t.datetime :rejected_at
      t.timestamps

      t.index :instagram_url, unique: true
    end
  end
end
