# frozen_string_literal: true

class CreatePhotoFaces < ActiveRecord::Migration[7.1]
  def up
    create_table :photo_faces do |t|
      t.references :photo, null: false, foreign_key: { on_delete: :cascade }
      t.float :x, null: false
      t.float :y, null: false
      t.float :width, null: false
      t.float :height, null: false
      t.integer :pixels, null: false
      t.binary :descriptor
    end

    create_table :photo_face_rejections do |t|
      t.references :photo_face, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :person, foreign_key: { on_delete: :cascade }
      t.string :name
      t.datetime :created_at, null: false
      t.index %i[photo_face_id person_id], unique: true
      t.index %i[photo_face_id name], unique: true
      t.check_constraint '(person_id IS NULL) <> (name IS NULL)', name: 'photo_face_rejections_person_or_name_check'
    end

    execute 'ALTER TABLE photo_tags ADD COLUMN photo_face_id integer REFERENCES photo_faces(id) ON DELETE SET NULL'
    add_index :photo_tags, :photo_face_id, unique: true
    add_index :photo_tags, :name
    add_column :photos, :faces_read_at, :datetime
  end

  def down
    execute 'ALTER TABLE photos DROP COLUMN faces_read_at'
    remove_index :photo_tags, :name
    remove_reference :photo_tags, :photo_face, index: { unique: true }, foreign_key: { on_delete: :nullify }
    drop_table :photo_face_rejections
    drop_table :photo_faces
  end
end
