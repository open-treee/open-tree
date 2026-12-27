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
  class Video < Recording
    CONTENT_TYPES = %w[video/mp4 video/quicktime video/webm].freeze
    FORMATS = 'an MP4, MOV or WebM video'
  end
end
