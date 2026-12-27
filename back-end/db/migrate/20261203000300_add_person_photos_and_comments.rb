class AddPersonPhotosAndComments < ActiveRecord::Migration[7.1]
  def change
    add_reference :photos, :person, foreign_key: { to_table: :people, on_delete: :nullify }

    create_table :authors do |t|
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.timestamps
    end

    create_table :photo_comments do |t|
      t.references :photo, null: false, foreign_key: { on_delete: :cascade }
      t.references :author, null: false, foreign_key: true
      t.text :body, null: false
      t.timestamps
    end
  end
end
