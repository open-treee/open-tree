class CreatePhotoTags < ActiveRecord::Migration[7.1]
  def change
    create_table :photo_tags do |t|
      t.references :photo, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :person, null: false, foreign_key: { on_delete: :cascade }
      t.float :x, null: false
      t.float :y, null: false
      t.float :width, null: false
      t.float :height, null: false
      t.timestamps

      t.index %i[photo_id person_id], unique: true
    end
  end
end
