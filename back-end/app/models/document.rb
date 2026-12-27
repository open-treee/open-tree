# frozen_string_literal: true

# == Schema Information
#
# Table name: documents
#
#  id          :integer          not null, primary key
#  description :text
#  title       :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  couple_id   :integer
#  person_id   :integer
#
# Indexes
#
#  index_documents_on_couple_id  (couple_id)
#  index_documents_on_person_id  (person_id)
#
# Foreign Keys
#
#  couple_id  (couple_id => couples.id) ON DELETE => nullify
#  person_id  (person_id => people.id) ON DELETE => nullify
#
class Document < ApplicationRecord
  TITLE_MAX_LENGTH = 255
  DESCRIPTION_MAX_LENGTH = 20_000
  CONTENT_TYPES = %w[
    application/pdf text/plain text/csv
    application/msword application/vnd.openxmlformats-officedocument.wordprocessingml.document
    application/vnd.ms-excel application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
  ].concat(ImageUpload::CONTENT_TYPES).freeze
  FORMATS = 'a PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word file'
  PERSON_INCLUDES = { avatar_attachment: :blob }.freeze

  belongs_to :person, optional: true, inverse_of: :documents
  belongs_to :couple, optional: true, inverse_of: :documents
  has_one_attached :file

  include FileValidation
  include Trackable

  scope :newest_first, -> { order(id: :desc) }
  scope :of_person_and_families, ->(person) { where(person:).or(where(couple: person.couples)) }
  scope :with_details, lambda {
    includes(person: PERSON_INCLUDES, couple: { man: PERSON_INCLUDES, woman: PERSON_INCLUDES }).with_attached_file
  }

  normalizes :title, with: ->(title) { title.squish.presence }
  normalizes :description, with: ->(description) { description.strip.presence }
  validates :title, length: { maximum: TITLE_MAX_LENGTH }
  validates :description, length: { maximum: DESCRIPTION_MAX_LENGTH }
  validate :belongs_to_one_owner

  def display_name = title || file.filename&.base

  private

  def activity_person_id = person_id || couple&.man_id || couple&.woman_id

  def belongs_to_one_owner
    errors.add(:base, 'Choose either a person or a family.') if person_id && couple_id
  end
end
