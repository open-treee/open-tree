# frozen_string_literal: true

# == Schema Information
#
# Table name: merge_couple_requests
#
#  id            :integer          not null, primary key
#  applied_at    :datetime
#  choices       :json             not null
#  merged_couple :json
#  status        :string           default("draft"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  couple_a_id   :bigint
#  couple_b_id   :bigint
#
# Indexes
#
#  index_merge_couple_requests_on_couple_a_id  (couple_a_id)
#  index_merge_couple_requests_on_couple_b_id  (couple_b_id)
#
# Foreign Keys
#
#  couple_a_id  (couple_a_id => couples.id) ON DELETE => nullify
#  couple_b_id  (couple_b_id => couples.id) ON DELETE => nullify
#
class MergeCoupleRequest < ApplicationRecord
  include MergeChoices

  MERGE_FIELDS = %w[start_date end_date man_position woman_position].freeze
  STATUSES = %w[draft applied].freeze

  with_options class_name: 'Couple', optional: true do
    belongs_to :couple_a
    belongs_to :couple_b
  end
  has_many :merge_ambiguous_items, dependent: :destroy
  accepts_nested_attributes_for :merge_ambiguous_items, reject_if: ->(attributes) { attributes['id'].blank? }

  validates :couple_a, :couple_b, presence: true, on: :create
  validates :status, inclusion: { in: STATUSES }
  validate :couples_are_distinct, on: :create
  validate :still_draft, on: :update

  after_create :pair_partners
  before_destroy { throw(:abort) if applied? }

  def draft?
    status == 'draft'
  end

  def applied?
    status == 'applied'
  end

  def display_name
    "Merge ##{id}"
  end

  def merge_values(field)
    [couple_a&.public_send(field), (couple_b&.attributes || merged_couple || {})[field]]
  end

  def family(side)
    couple = public_send("couple_#{side}")
    return Person.none unless couple&.man_id || couple&.woman_id

    Person.where(id: [couple.man_id, couple.woman_id].compact).or(couple.children)
  end

  def unpaired_children(side)
    paired_ids = merge_ambiguous_items.map { |item| item.public_send("person_#{side}_id") }
    public_send("couple_#{side}").children.where.not(id: paired_ids).order(:id)
  end

  def partner_ids(side)
    couple = public_send("couple_#{side}")
    [couple&.man_id, couple&.woman_id].compact
  end

  private

  def couples_are_distinct
    errors.add(:couple_b, 'must be a different couple.') if couple_a_id && couple_a_id == couple_b_id
  end

  def still_draft
    errors.add(:base, 'An applied merge cannot be changed.') if status_in_database == 'applied'
  end

  def pair_partners
    Couple::PERSON_ROLES.each do |role|
      person_a_id = couple_a.public_send("#{role}_id")
      person_b_id = couple_b.public_send("#{role}_id")
      next unless person_a_id && person_b_id && person_a_id != person_b_id

      merge_ambiguous_items.create!(person_a_id:, person_b_id:)
    end
  end
end
