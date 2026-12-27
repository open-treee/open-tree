# frozen_string_literal: true

module Instagram
  module CandidateProject
    class Create < ApplicationService
      def initialize(admin_user, profile_url, candidates)
        super()
        @admin_user = admin_user
        @profile = Instagram::Profile.new(profile_url)
        @candidates = candidates
      end

      def call
        InstagramCandidateProject.transaction do
          create_project.tap { |project| create_candidates(project) }
        end
      end

      private

      attr_reader :admin_user, :profile, :candidates

      def create_project
        InstagramCandidateProject.create!(admin_user:, source_url: profile.url, source_username: profile.username)
      end

      def create_candidates(project)
        candidates.each { |candidate| create_candidate(project, candidate) }
      end

      def create_candidate(project, candidate)
        project.instagram_candidate_people.create!(
          username: candidate.fetch(:username),
          first_name: candidate.fetch(:first_name),
          last_name: candidate.fetch(:last_name),
          profile_pic_url: candidate[:profile_pic_url],
          review_status: InstagramCandidatePerson::REVIEW_STATUSES.first,
          review_reason: 'Waiting for the profile photo check.'
        )
      end
    end
  end
end
