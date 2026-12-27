# frozen_string_literal: true

class AllowPhotoTagsWithoutAPerson < ActiveRecord::Migration[7.1]
  def change
    add_column :photo_tags, :name, :string
    change_column_null :photo_tags, :person_id, true
    add_check_constraint :photo_tags, '(person_id IS NULL) <> (name IS NULL)', name: 'photo_tags_person_or_name_check'
  end
end
