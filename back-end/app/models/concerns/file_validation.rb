# frozen_string_literal: true

module FileValidation
  extend ActiveSupport::Concern

  MAX_FILE_SIZE = 100.megabytes

  included do
    validates :file, presence: true
    validate :file_is_supported, :file_is_not_too_large, if: -> { file.attached? }
  end

  private

  def file_is_supported
    return if self.class::CONTENT_TYPES.include?(file.content_type)

    errors.add(:file, "must be #{self.class::FORMATS}")
  end

  def file_is_not_too_large
    return if file.byte_size <= MAX_FILE_SIZE

    errors.add(:file, "must not be larger than #{MAX_FILE_SIZE.to_fs(:human_size)}")
  end
end
