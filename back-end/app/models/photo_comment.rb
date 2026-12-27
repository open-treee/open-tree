# == Schema Information
#
# Table name: photo_comments
#
#  id                  :integer          not null, primary key
#  body                :text             not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  author_id           :integer          not null
#  facebook_comment_id :string
#  photo_id            :integer          not null
#
# Indexes
#
#  index_photo_comments_on_author_id                         (author_id)
#  index_photo_comments_on_photo_id                          (photo_id)
#  index_photo_comments_on_photo_id_and_facebook_comment_id  (photo_id,facebook_comment_id) UNIQUE
#
# Foreign Keys
#
#  author_id  (author_id => authors.id)
#  photo_id   (photo_id => photos.id) ON DELETE => cascade
#
class PhotoComment < ApplicationRecord
  belongs_to :photo, inverse_of: :comments
  belongs_to :author

  normalizes :body, with: ->(body) { body.strip }
  validates :body, presence: true

  include Trackable

  private

  # Comments go with their photo; the photo's own entry says it was deleted.
  def track_activity? = !destroyed_by_association

  def activity_name = body.to_s.truncate(80)

  def activity_person_id = photo.owner_id
end
