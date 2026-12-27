# frozen_string_literal: true

# == Schema Information
#
# Table name: documents
#
#  id                :integer          not null, primary key
#  description       :text
#  folder            :string
#  title             :string
#  uuid              :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  couple_id         :integer
#  document_group_id :integer
#  person_id         :integer
#
# Indexes
#
#  index_documents_on_couple_id          (couple_id)
#  index_documents_on_document_group_id  (document_group_id)
#  index_documents_on_person_id          (person_id)
#  index_documents_on_uuid               (uuid) UNIQUE
#
# Foreign Keys
#
#  couple_id          (couple_id => couples.id) ON DELETE => nullify
#  document_group_id  (document_group_id => document_groups.id) ON DELETE => nullify
#  person_id          (person_id => people.id) ON DELETE => nullify
#
class Document < ApplicationRecord
  TITLE_MAX_LENGTH = 255
  DESCRIPTION_MAX_LENGTH = 20_000
  FOLDER_MAX_LENGTH = 1_000
  CONTENT_TYPES = %w[
    application/pdf text/plain text/csv
    application/msword application/vnd.openxmlformats-officedocument.wordprocessingml.document
    application/vnd.ms-excel application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
  ].concat(ImageUpload::CONTENT_TYPES).freeze
  FORMATS = 'a PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word file'

  belongs_to :document_group, optional: true, inverse_of: :documents
  has_one_attached :file

  include FileValidation
  include Trackable
  include PersonOrFamilyOwned
  include TextSearchable

  scope :ungrouped, -> { where(document_group_id: nil) }
  scope :with_details, -> { with_owner.with_attached_file }

  before_create { self.uuid ||= SecureRandom.uuid }

  normalizes :title, with: ->(title) { title.squish.presence }
  normalizes :description, with: ->(description) { description.strip.presence }
  validates :title, length: { maximum: TITLE_MAX_LENGTH }
  validates :description, length: { maximum: DESCRIPTION_MAX_LENGTH }
  validates :folder, length: { maximum: FOLDER_MAX_LENGTH }
  validates :person_id, :couple_id, absence: true, if: :document_group_id

  def display_name = title || file.filename&.base

  def owner_person_id = document_group ? document_group.owner_person_id : super

  def copy_in_group
    return unless document_group && file.attached?

    same_file = { checksum: file.blob.checksum, filename: file.filename.to_s }
    document_group.documents.joins(:file_blob).find_by(folder:, active_storage_blobs: same_file)
  end

  private

  def track_activity? = !(document_group_id && previously_new_record?)
end
