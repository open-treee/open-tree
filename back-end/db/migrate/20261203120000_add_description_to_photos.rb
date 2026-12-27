# frozen_string_literal: true

class AddDescriptionToPhotos < ActiveRecord::Migration[7.1]
  def change
    add_column :photos, :description, :text
  end
end
