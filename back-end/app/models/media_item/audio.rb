# frozen_string_literal: true

# == Schema Information
#
# Table name: media_items
#
#  id         :integer          not null, primary key
#  body       :text
#  kind       :string           not null
#  title      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  person_id  :integer          not null
#
# Indexes
#
#  index_media_items_on_person_id  (person_id)
#
# Foreign Keys
#
#  person_id  (person_id => people.id)
#
class MediaItem
  class Audio < Recording
    SHARED_CONTAINERS = %w[video/mp4 video/webm].freeze
    CONTENT_TYPES = %w[
      audio/mpeg audio/mp4 audio/aac audio/x-wav audio/ogg audio/vorbis audio/opus audio/webm audio/flac
    ].concat(SHARED_CONTAINERS).freeze
    FORMATS = 'an MP3, M4A, AAC, WAV, OGG, WebM or FLAC recording'
  end
end
