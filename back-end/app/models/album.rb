# == Schema Information
#
# Table name: albums
#
#  id           :integer          not null, primary key
#  facebook_url :string
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  person_id    :integer
#
# Indexes
#
#  index_albums_on_person_id_and_facebook_url  (person_id,facebook_url) UNIQUE
#
# Foreign Keys
#
#  person_id  (person_id => people.id) ON DELETE => nullify
#
class Album < ApplicationRecord
  TITLE_MAX_LENGTH = 255

  belongs_to :person, optional: true, inverse_of: :albums
  has_many :photos, dependent: :nullify, inverse_of: :album

  scope :unassigned, -> { where(person_id: nil) }

  normalizes :title, with: ->(title) { title.squish }
  validates :title, presence: true, length: { maximum: TITLE_MAX_LENGTH }

  def destroy_with_photos!
    transaction do
      photos.destroy_all
      destroy!
    end
  end

  def destroy_keeping_photos!
    transaction do
      photos.where(facebook_photo_id: person.photos.facebook_photo_ids).update_all(facebook_photo_id: nil) if person
      photos.update_all(person_id:, album_id: nil)
      reload.destroy!
    end
  end
end
