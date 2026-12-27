# frozen_string_literal: true

class CreateMediaItems < ActiveRecord::Migration[7.1]
  def change
    create_table :media_items do |t|
      t.references :person, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :title
      t.text :body
      t.timestamps
    end
  end
end
