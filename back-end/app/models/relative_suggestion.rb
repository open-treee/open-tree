# frozen_string_literal: true

# == Schema Information
#
# Table name: relative_suggestions
#
#  id           :integer          not null, primary key
#  reasons      :json             not null
#  relation     :string           not null
#  reviewed_at  :datetime
#  score        :integer          not null
#  status       :string           default("pending"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  candidate_id :integer          not null
#  person_id    :integer          not null
#
# Indexes
#
#  idx_on_person_id_candidate_id_relation_0363fcf385  (person_id,candidate_id,relation) UNIQUE
#  index_relative_suggestions_on_candidate_id         (candidate_id)
#  index_relative_suggestions_on_status               (status)
#
# Foreign Keys
#
#  candidate_id  (candidate_id => people.id) ON DELETE => cascade
#  person_id     (person_id => people.id) ON DELETE => cascade
#
# A person the tree might be missing as someone's father, mother or sibling. Nothing changes in the
# tree until an admin accepts it.
class RelativeSuggestion < ApplicationRecord
  RELATIONS = %w[father mother sibling].freeze
  STATUSES = %w[pending accepted rejected].freeze
  InvalidSuggestion = Class.new(StandardError)

  belongs_to :person, inverse_of: :relative_suggestions
  belongs_to :candidate, class_name: 'Person', inverse_of: :candidate_suggestions

  validates :relation, inclusion: { in: RELATIONS }
  validates :status, inclusion: { in: STATUSES }
  validates :score, presence: true
  validates :candidate_id, uniqueness: { scope: %i[person_id relation] }

  STATUSES.each { |status| scope status, -> { where(status:) } }

  # Swaps the pending suggestions of these people for fresh ones. Reviewed pairs are never suggested again.
  def self.replace_pending!(person_ids, suggestions)
    transaction do
      reviewed = where(person_id: person_ids).where.not(status: 'pending')
                                             .pluck(:person_id, :candidate_id, :relation).to_set
      pending.where(person_id: person_ids).delete_all
      suggestions.map(&:attributes)
                 .reject { |row| reviewed.include?(row.values_at(:person_id, :candidate_id, :relation)) }
                 .each { |row| create!(row) }.size
    end
  end

  def pending?
    status == 'pending'
  end

  def accept!
    review!('accepted') do
      person.update!(parent_attributes)
      # Other guesses for the parents just filled in no longer apply.
      self.class.pending.where(person:, relation: filled_relations).where.not(id:).delete_all
    end
  end

  def reject!
    review!('rejected')
  end

  private

  def review!(status)
    transaction do
      lock!
      raise InvalidSuggestion, 'This suggestion was already reviewed.' unless pending?

      yield if block_given?
      update!(status:, reviewed_at: Time.current)
    end
  end

  def parent_attributes
    attributes = case relation
                 when 'father' then { father_id: candidate.id }
                 when 'mother' then { mother_id: candidate.id }
                 else { father_id: candidate.father_id, mother_id: candidate.mother_id }.compact
                 end
    occupied = attributes.keys.find { |field| person[field].present? }
    raise InvalidSuggestion, "#{person.display_name} already has a #{occupied.to_s.delete_suffix('_id')}." if occupied

    attributes
  end

  def filled_relations
    [('father' if person.father_id), ('mother' if person.mother_id), 'sibling'].compact
  end
end
