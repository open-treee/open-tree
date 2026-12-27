# frozen_string_literal: true

# == Schema Information
#
# Table name: photo_face_rejections
#
#  id            :integer          not null, primary key
#  name          :string
#  created_at    :datetime         not null
#  person_id     :integer
#  photo_face_id :integer          not null
#
# Indexes
#
#  index_photo_face_rejections_on_person_id                    (person_id)
#  index_photo_face_rejections_on_photo_face_id_and_name       (photo_face_id,name) UNIQUE
#  index_photo_face_rejections_on_photo_face_id_and_person_id  (photo_face_id,person_id) UNIQUE
#
# Foreign Keys
#
#  person_id      (person_id => people.id) ON DELETE => cascade
#  photo_face_id  (photo_face_id => photo_faces.id) ON DELETE => cascade
#
class PhotoFaceRejection < ApplicationRecord
  include PhotoIdentity

  belongs_to :face, class_name: 'PhotoFace', foreign_key: :photo_face_id, inverse_of: :rejections
end
