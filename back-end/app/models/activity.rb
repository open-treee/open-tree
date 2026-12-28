# frozen_string_literal: true

# == Schema Information
#
# Table name: activities
#
#  id            :integer          not null, primary key
#  action        :string           not null
#  changeset     :json             not null
#  subject_name  :string           not null
#  subject_type  :string           not null
#  created_at    :datetime         not null
#  admin_user_id :integer
#  person_id     :integer
#  subject_id    :bigint           not null
#
# Indexes
#
#  index_activities_on_admin_user_id                (admin_user_id)
#  index_activities_on_created_at                   (created_at)
#  index_activities_on_person_id                    (person_id)
#  index_activities_on_subject_type_and_subject_id  (subject_type,subject_id)
#
# Foreign Keys
#
#  admin_user_id  (admin_user_id => admin_users.id) ON DELETE => nullify
#  person_id      (person_id => people.id) ON DELETE => nullify
#
# One entry of the changes feed: something was added, changed, deleted or restored, and by whom.
# The subject may be gone (a hard-deleted person), so its name is kept with the entry.
class Activity < ApplicationRecord
  ACTIONS = %w[created updated deleted restored].freeze
  SUBJECT_TYPES = %w[Person Couple Photo PhotoComment MediaItem Document DocumentGroup GodparentLink].freeze
  PAGE_SIZE = 50

  belongs_to :person, optional: true
  belongs_to :admin_user, optional: true

  validates :action, inclusion: { in: ACTIONS }
  validates :subject_type, inclusion: { in: SUBJECT_TYPES }
  validates :subject_id, :subject_name, presence: true

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # A person's own changes, their couples' and their photos'.
  def self.for_person(person)
    where(person:).or(where(subject_type: 'Couple', subject_id: person.couples.map(&:id)))
  end

  # Newest first, PAGE_SIZE at a time; `before` is the id of the last entry already shown.
  def self.page(before: nil)
    scope = newest_first.includes(:admin_user, person: { avatar_attachment: :blob })
    return scope.limit(PAGE_SIZE) if before.blank?

    last = find_by(id: before)
    return none unless last

    scope.where('activities.created_at < :at OR (activities.created_at = :at AND activities.id < :id)',
                at: last.created_at, id: last.id).limit(PAGE_SIZE)
  end
end
