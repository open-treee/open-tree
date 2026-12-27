# frozen_string_literal: true

# == Schema Information
#
# Table name: photo_tags
#
#  id            :integer          not null, primary key
#  height        :float            not null
#  name          :string
#  width         :float            not null
#  x             :float            not null
#  y             :float            not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  person_id     :integer
#  photo_face_id :integer
#  photo_id      :integer          not null
#
# Indexes
#
#  index_photo_tags_on_name                    (name)
#  index_photo_tags_on_person_id               (person_id)
#  index_photo_tags_on_photo_face_id           (photo_face_id) UNIQUE
#  index_photo_tags_on_photo_id_and_person_id  (photo_id,person_id) UNIQUE
#
# Foreign Keys
#
#  person_id      (person_id => people.id) ON DELETE => cascade
#  photo_face_id  (photo_face_id => photo_faces.id) ON DELETE => nullify
#  photo_id       (photo_id => photos.id) ON DELETE => cascade
#
class PhotoTag < ApplicationRecord
  include PhotoIdentity

  POSITION_RANGE = (0.0..1.0)
  SIZE_RANGE = (0.01..1.0)
  NAME_MAX_LENGTH = 200

  belongs_to :photo, inverse_of: :tags
  belongs_to :face, class_name: 'PhotoFace', foreign_key: :photo_face_id, optional: true, inverse_of: :tag

  normalizes :name, with: ->(name) { name.squish }
  validates :person_id, uniqueness: { scope: :photo_id }, allow_nil: true
  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }, unless: :person
  validates :name, absence: true, if: :person
  validates :x, :y, numericality: { in: POSITION_RANGE }
  validates :width, :height, numericality: { in: SIZE_RANGE }

  before_create { self.face ||= face_inside }

  scope :examples, lambda {
    joins(:face).merge(PhotoFace.comparable).left_joins(:person).where(people: { deleted_at: nil })
                .includes(:face, person: { avatar_attachment: :blob })
  }

  def display_name = person&.display_name || name

  def attach_face! = update!(face: face_inside)

  private

  def face_inside
    middle = PhotoFace.new(x:, y:, width:, height:)
    photo.faces.unsigned.select { |face| covers?(face.center) }.min_by { |face| face.distance_to(middle) }
  end

  def covers?(point)
    point.first.between?(x, x + width) && point.last.between?(y, y + height)
  end
end
