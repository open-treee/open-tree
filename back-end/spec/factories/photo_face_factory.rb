# == Schema Information
#
# Table name: photo_faces
#
#  id         :integer          not null, primary key
#  descriptor :binary
#  height     :float            not null
#  pixels     :integer          not null
#  width      :float            not null
#  x          :float            not null
#  y          :float            not null
#  photo_id   :integer          not null
#
# Indexes
#
#  index_photo_faces_on_photo_id  (photo_id)
#
# Foreign Keys
#
#  photo_id  (photo_id => photos.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :photo_face do
    transient { likeness { 0.0 } }

    photo
    x { 0.4 }
    y { 0.4 }
    width { 0.2 }
    height { 0.2 }
    pixels { 80 }
    numbers { [likeness, *Array.new(PhotoFace::DESCRIPTOR_SIZE - 1, 0.0)] }
  end
end
