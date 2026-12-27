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
  class Recording < MediaItem
    MAX_FILE_SIZE = 100.megabytes

    validates :file, presence: true
    validate :file_is_playable, :file_is_not_too_large, if: -> { file.attached? }

    private

    def file_is_playable
      return if self.class::CONTENT_TYPES.include?(file.content_type)

      errors.add(:file, "must be #{self.class::FORMATS}")
    end

    def file_is_not_too_large
      return if file.byte_size <= MAX_FILE_SIZE

      errors.add(:file, "must not be larger than #{MAX_FILE_SIZE.to_fs(:human_size)}")
    end
  end
end
