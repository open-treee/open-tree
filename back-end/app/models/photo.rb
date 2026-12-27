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
class Photo < ApplicationRecord
  DESCRIPTION_MAX_LENGTH = 20_000
  AUTHOR_INCLUDES = { avatar_attachment: :blob, person: { avatar_attachment: :blob } }.freeze
  GALLERY_INCLUDES = {
    photo_attachment: :blob,
    back_attachment: :blob,
    comments: { author: AUTHOR_INCLUDES },
    tags: { person: { avatar_attachment: :blob } }
  }.freeze

  belongs_to :person, optional: true, inverse_of: :photos
  belongs_to :album, optional: true, inverse_of: :photos
  has_many :comments, -> { order(:id) }, class_name: 'PhotoComment', inverse_of: :photo, dependent: :destroy
  has_many :likes, class_name: 'PhotoLike', inverse_of: :photo, dependent: :delete_all
  has_many :tags, -> { order(:id) }, class_name: 'PhotoTag', inverse_of: :photo, dependent: :delete_all
  has_many :faces, class_name: 'PhotoFace', inverse_of: :photo, dependent: :delete_all
  has_one_attached :photo
  has_one_attached :back

  scope :unassigned, -> { where(person_id: nil, album_id: nil) }
  scope :for_gallery, -> { includes(GALLERY_INCLUDES) }
  scope :owned_by, ->(person) { where(person:).or(where(album: person.albums)) }
  scope :with_file, lambda { |path|
    joins(:photo_blob).where(active_storage_blobs: { checksum: Digest::MD5.file(path).base64digest })
  }

  scope :faces_unread, -> { where(faces_read_at: nil).joins(:photo_attachment) }
  scope :albums_first, -> { order(arel_table[:album_id].eq(nil), :id) }

  normalizes :description, with: ->(description) { description.strip.presence }
  validates :description, length: { maximum: DESCRIPTION_MAX_LENGTH }

  include Trackable

  def self.facebook_photo_ids = where.not(facebook_photo_id: nil).pluck(:facebook_photo_id)

  def facebook_url
    "https://www.facebook.com/photo/?fbid=#{facebook_photo_id}" if facebook_photo_id
  end

  def record_faces!(faces_attributes)
    transaction do
      next unless self.class.where(id:, faces_read_at: nil).update_all(faces_read_at: Time.current).positive?

      faces.create!(faces_attributes)
      tags.where(photo_face_id: nil).find_each(&:attach_face!)
    end
    reload
  end

  def owner = person || album&.person

  def owner_id = person_id || album&.person_id

  private

  def activity_name = description.to_s.truncate(60).presence || "Photo #{id}"

  def activity_person_id = owner_id
end
