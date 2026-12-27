# frozen_string_literal: true

class CreatePhotoLikes < ActiveRecord::Migration[7.1]
  def up
    remove_index :authors, name: :index_authors_on_facebook_key
    execute 'ALTER TABLE authors RENAME COLUMN facebook_key TO profile_key'
    add_index :authors, :profile_key, unique: true

    create_table :photo_likes do |t|
      t.references :photo, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :author, null: false, foreign_key: true
      t.string :network, null: false
      t.string :reaction, null: false, default: 'like'
      t.timestamps
      t.index %i[photo_id author_id network], unique: true
    end
    add_column :photos, :likes_count, :integer, null: false, default: 0
    add_column :photos, :facebook_likes_count, :integer
    add_column :photos, :facebook_shares_count, :integer
  end

  def down
    execute 'ALTER TABLE photos DROP COLUMN facebook_shares_count'
    execute 'ALTER TABLE photos DROP COLUMN facebook_likes_count'
    execute 'ALTER TABLE photos DROP COLUMN likes_count'
    drop_table :photo_likes

    remove_index :authors, :profile_key
    execute 'ALTER TABLE authors RENAME COLUMN profile_key TO facebook_key'
    add_index :authors, :facebook_key, unique: true
  end
end
