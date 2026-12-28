# frozen_string_literal: true

# == Schema Information
#
# Table name: document_groups
#
#  id          :integer          not null, primary key
#  description :text
#  title       :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  couple_id   :integer
#  person_id   :integer
#
# Indexes
#
#  index_document_groups_on_couple_id  (couple_id)
#  index_document_groups_on_person_id  (person_id)
#
# Foreign Keys
#
#  couple_id  (couple_id => couples.id) ON DELETE => nullify
#  person_id  (person_id => people.id) ON DELETE => nullify
#
class DocumentGroup < ApplicationRecord
  TITLE_MAX_LENGTH = 255
  DESCRIPTION_MAX_LENGTH = 20_000

  has_many :documents, dependent: :nullify, inverse_of: :document_group

  include Trackable
  include PersonOrFamilyOwned
  include TextSearchable

  scope :with_details, -> { with_owner.includes(documents: { file_attachment: :blob }) }

  normalizes :title, with: ->(title) { title.squish }
  normalizes :description, with: ->(description) { description.strip.presence }
  validates :title, presence: true, length: { maximum: TITLE_MAX_LENGTH }
  validates :description, length: { maximum: DESCRIPTION_MAX_LENGTH }

  def display_name = title

  def destroy_with_documents!
    transaction do
      documents.destroy_all
      destroy!
    end
  end

  def destroy_keeping_documents!
    transaction do
      documents.update_all(person_id:, couple_id:, document_group_id: nil)
      destroy!
    end
  end
end
