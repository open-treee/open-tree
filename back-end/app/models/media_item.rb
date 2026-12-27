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
class MediaItem < ApplicationRecord
  KINDS = %w[video audio text document].freeze
  TITLE_MAX_LENGTH = 255
  BODY_MAX_LENGTH = 100_000
  NAME_FROM_BODY_LENGTH = 60

  self.inheritance_column = :kind

  belongs_to :person, inverse_of: :media_items
  has_one_attached :file

  scope :newest_first, -> { order(id: :desc) }

  normalizes :title, with: ->(title) { title.squish.presence }
  normalizes :body, with: ->(body) { body.strip.presence }
  validates :kind, inclusion: { in: KINDS }
  validates :title, length: { maximum: TITLE_MAX_LENGTH }
  validates :body, length: { maximum: BODY_MAX_LENGTH }

  include Trackable

  def self.sti_name = name.demodulize.underscore

  def self.sti_class_for(kind)
    raise ActiveRecord::SubclassNotFound, "Unknown kind of media: #{kind}" unless KINDS.include?(kind)

    const_get(kind.camelize)
  end

  def display_name
    title || file.filename&.base || body.to_s.truncate(NAME_FROM_BODY_LENGTH)
  end

  private

  def track_activity? = !destroyed_by_association

  def activity_person_id = person_id
end
