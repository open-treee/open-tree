class AddFacebookCommentSources < ActiveRecord::Migration[7.1]
  def change
    add_column :authors, :facebook_key, :string
    add_index :authors, :facebook_key, unique: true

    add_column :photo_comments, :facebook_comment_id, :string
    add_index :photo_comments, %i[photo_id facebook_comment_id], unique: true
  end
end
