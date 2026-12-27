# frozen_string_literal: true

class CreatePersonFaces < ActiveRecord::Migration[7.1]
  def change
    create_table :person_faces do |t|
      t.references :person, null: false, index: { unique: true }, foreign_key: { on_delete: :cascade }
      t.string :avatar_checksum, null: false
      t.json :descriptor
      t.timestamps
    end
  end
end
