# frozen_string_literal: true

# == Schema Information
#
# Table name: photo_faces
#
#  id         :integer          not null, primary key
#  descriptor :binary
#  height     :float            not null
#  pixels     :integer          not null
#  width      :float            not null
#  x          :float            not null
#  y          :float            not null
#  photo_id   :integer          not null
#
# Indexes
#
#  index_photo_faces_on_photo_id  (photo_id)
#
# Foreign Keys
#
#  photo_id  (photo_id => photos.id) ON DELETE => cascade
#
class PhotoFace < ApplicationRecord
  MIN_COMPARABLE_PIXELS = 20
  MIN_CLEAR_PIXELS = 40
  DESCRIPTOR_SIZE = Person::Face::DESCRIPTOR_SIZE
  DESCRIPTOR_SCALE = 200
  DESCRIPTOR_FORMAT = 'c*'
  BYTE_RANGE = (-127..127)
  HALF = 0.5

  belongs_to :photo, inverse_of: :faces
  has_one :tag, class_name: 'PhotoTag', inverse_of: :face, dependent: :nullify
  has_many :rejections, class_name: 'PhotoFaceRejection', inverse_of: :face, dependent: :delete_all

  validates :x, :y, numericality: { in: PhotoTag::POSITION_RANGE }
  validates :width, :height, numericality: { in: PhotoTag::SIZE_RANGE }
  validates :pixels, numericality: { greater_than_or_equal_to: 0 }
  validates :descriptor, length: { is: DESCRIPTOR_SIZE }, allow_nil: true

  scope :comparable, -> { where.not(descriptor: nil) }
  scope :clear, -> { comparable.where(pixels: MIN_CLEAR_PIXELS..) }
  scope :unsigned, -> { where.missing(:tag) }

  def self.pack(numbers)
    numbers&.map { |number| (Float(number) * DESCRIPTOR_SCALE).round.clamp(BYTE_RANGE) }&.pack(DESCRIPTOR_FORMAT)
  end

  def self.unpack(descriptor) = descriptor.unpack(DESCRIPTOR_FORMAT)

  def numbers=(numbers)
    self.descriptor = pixels.to_i >= MIN_COMPARABLE_PIXELS ? self.class.pack(numbers) : nil
  end

  def clear? = pixels >= MIN_CLEAR_PIXELS

  def frame = slice(:x, :y, :width, :height).symbolize_keys

  def center = [x + (width * HALF), y + (height * HALF)]

  def distance_to(other) = Math.hypot(*center.zip(other.center).map { |from, to| from - to })

  def sign!(identity)
    photo.tags.create!(**identity, **frame, face: self)
  end
end
