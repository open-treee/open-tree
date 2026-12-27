# frozen_string_literal: true

# == Schema Information
#
# Table name: instagram_candidate_people
#
#  id                             :integer          not null, primary key
#  face_descriptor                :json
#  face_distance                  :float
#  first_name                     :string           not null
#  last_name                      :string           not null
#  profile_pic_url                :string
#  review_reason                  :text
#  review_status                  :string           default("checking"), not null
#  username                       :string           not null
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  instagram_candidate_project_id :integer          not null
#  matched_person_id              :integer
#  person_id                      :integer
#
# Indexes
#
#  index_instagram_candidate_people_on_matched_person_id     (matched_person_id)
#  index_instagram_candidate_people_on_person_id             (person_id)
#  index_instagram_candidate_people_on_project_and_username  (instagram_candidate_project_id,username) UNIQUE
#
# Foreign Keys
#
#  instagram_candidate_project_id  (instagram_candidate_project_id => instagram_candidate_projects.id)
#  matched_person_id               (matched_person_id => people.id)
#  person_id                       (person_id => people.id)
#
class InstagramCandidatePerson < ApplicationRecord
  REVIEW_STATUSES = %w[checking ready duplicate uncheckable no_face added].freeze

  belongs_to :instagram_candidate_project, inverse_of: :instagram_candidate_people
  belongs_to :matched_person, class_name: 'Person', optional: true
  belongs_to :person, optional: true
  has_one_attached :profile_photo

  validates :username, :first_name, :last_name, presence: true
  validates :username, uniqueness: { scope: :instagram_candidate_project_id }
  validates :review_status, inclusion: { in: REVIEW_STATUSES }
  validates :face_distance, numericality: true, allow_nil: true
end
