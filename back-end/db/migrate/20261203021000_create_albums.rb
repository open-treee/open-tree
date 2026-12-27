class CreateAlbums < ActiveRecord::Migration[7.1]
  def change
    create_table :albums do |t|
      t.references :person, foreign_key: { on_delete: :nullify }, index: false
      t.string :title, null: false
      t.string :facebook_url
      t.timestamps
      t.index %i[person_id facebook_url], unique: true
    end

    add_reference :photos, :album, foreign_key: { on_delete: :nullify }, index: false
    add_column :photos, :facebook_photo_id, :string
    add_index :photos, %i[album_id facebook_photo_id], unique: true
    add_check_constraint :photos, 'person_id IS NULL OR album_id IS NULL', name: 'photos_single_owner'
  end
end
