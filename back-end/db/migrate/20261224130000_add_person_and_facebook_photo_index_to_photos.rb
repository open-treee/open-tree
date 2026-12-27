class AddPersonAndFacebookPhotoIndexToPhotos < ActiveRecord::Migration[7.1]
  def change
    add_index :photos, %i[person_id facebook_photo_id], unique: true
  end
end
