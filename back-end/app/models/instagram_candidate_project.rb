# frozen_string_literal: true

# == Schema Information
#
# Table name: instagram_candidate_projects
#
#  id              :integer          not null, primary key
#  source_url      :string           not null
#  source_username :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  admin_user_id   :integer          not null
#
# Indexes
#
#  index_instagram_candidate_projects_on_admin_user_id  (admin_user_id)
#
# Foreign Keys
#
#  admin_user_id  (admin_user_id => admin_users.id)
#
class InstagramCandidateProject < ApplicationRecord
  belongs_to :admin_user
  has_many :instagram_candidate_people, dependent: :destroy, inverse_of: :instagram_candidate_project

  validates :source_url, :source_username, presence: true
end
