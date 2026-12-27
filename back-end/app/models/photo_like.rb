# frozen_string_literal: true

# == Schema Information
#
# Table name: photo_likes
#
#  id         :integer          not null, primary key
#  network    :string           not null
#  reaction   :string           default("like"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  author_id  :integer          not null
#  photo_id   :integer          not null
#
# Indexes
#
#  index_photo_likes_on_author_id                           (author_id)
#  index_photo_likes_on_photo_id_and_author_id_and_network  (photo_id,author_id,network) UNIQUE
#
# Foreign Keys
#
#  author_id  (author_id => authors.id)
#  photo_id   (photo_id => photos.id) ON DELETE => cascade
#
class PhotoLike < ApplicationRecord
  REACTIONS = %w[like love care haha wow sad angry].freeze

  belongs_to :photo, inverse_of: :likes, counter_cache: :likes_count
  belongs_to :author

  validates :network, inclusion: { in: SocialAccount::NETWORKS }
  validates :reaction, inclusion: { in: REACTIONS }
  validates :author_id, uniqueness: { scope: %i[photo_id network] }

  scope :for_list, -> { includes(author: Photo::AUTHOR_INCLUDES).order(:id) }
end
