# frozen_string_literal: true

# == Schema Information
#
# Table name: merge_ambiguous_items
#
#  id                      :integer          not null, primary key
#  choices                 :json             not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  merge_couple_request_id :bigint           not null
#  person_a_id             :bigint
#  person_b_id             :bigint
#
# Indexes
#
#  idx_on_merge_couple_request_id_person_a_id_ab8747dfe8   (merge_couple_request_id,person_a_id) UNIQUE
#  idx_on_merge_couple_request_id_person_b_id_9574bcc935   (merge_couple_request_id,person_b_id) UNIQUE
#  index_merge_ambiguous_items_on_merge_couple_request_id  (merge_couple_request_id)
#  index_merge_ambiguous_items_on_person_a_id              (person_a_id)
#  index_merge_ambiguous_items_on_person_b_id              (person_b_id)
#
# Foreign Keys
#
#  merge_couple_request_id  (merge_couple_request_id => merge_couple_requests.id) ON DELETE => cascade
#  person_a_id              (person_a_id => people.id) ON DELETE => nullify
#  person_b_id              (person_b_id => people.id) ON DELETE => nullify
#
class MergeAmbiguousItem < ApplicationRecord
  include MergeChoices

  MERGE_FIELDS = %w[
    first_name last_name maiden_name third_name gender birth_date birth_place baptism_date baptism_place
    deceased end_date adopted city phone instagram_urls facebook_urls odnoklassniki_urls telegram_url
    father_id mother_id avatar
  ].freeze

  belongs_to :merge_couple_request
  with_options class_name: 'Person', optional: true do
    belongs_to :person_a
    belongs_to :person_b
  end
  has_one :merged_person, dependent: :nullify

  validates :person_a, :person_b, presence: true, on: :create
  validates :person_a_id, :person_b_id, uniqueness: { scope: :merge_couple_request_id }
  validate :request_is_draft, :people_are_distinct, :people_belong_to_their_families, on: :create

  def merge_values(field)
    return [person_a, person_b].map { |person| person&.avatar&.blob } if field == 'avatar'

    [person_a&.public_send(field), person_b ? person_b.public_send(field) : archived_value(field)]
  end

  def archived_value(field)
    merged_person&.person_attributes&.dig(field)
  end

  def person_b_name
    person_b&.display_name || merged_person&.display_name
  end

  def child?
    merge_couple_request.partner_ids(:a).exclude?(person_a_id)
  end

  private

  def request_is_draft
    errors.add(:base, 'An applied merge cannot be changed.') unless merge_couple_request&.draft?
  end

  def people_are_distinct
    errors.add(:person_b, 'must be a different person.') if person_a_id && person_a_id == person_b_id
  end

  def people_belong_to_their_families
    return unless merge_couple_request

    errors.add(:person_a, 'is not in couple A.') unless merge_couple_request.family(:a).exists?(id: person_a_id)
    errors.add(:person_b, 'is not in couple B.') unless merge_couple_request.family(:b).exists?(id: person_b_id)
  end
end
