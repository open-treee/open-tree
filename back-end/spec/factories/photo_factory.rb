# == Schema Information
#
# Table name: photos
#
#  id                    :integer          not null, primary key
#  description           :text
#  facebook_likes_count  :integer
#  facebook_shares_count :integer
#  faces_read_at         :datetime
#  likes_count           :integer          default(0), not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  album_id              :integer
#  facebook_photo_id     :string
#  person_id             :integer
#
# Indexes
#
#  index_photos_on_album_id_and_facebook_photo_id   (album_id,facebook_photo_id) UNIQUE
#  index_photos_on_person_id                        (person_id)
#  index_photos_on_person_id_and_facebook_photo_id  (person_id,facebook_photo_id) UNIQUE
#
# Foreign Keys
#
#  album_id   (album_id => albums.id) ON DELETE => nullify
#  person_id  (person_id => people.id) ON DELETE => nullify
#
FactoryBot.define do
  factory :photo
end
