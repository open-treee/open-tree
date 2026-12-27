# frozen_string_literal: true

module Api
  module InstagramCandidateSerialization
    private

    def project_json(project)
      candidates = reviewable_candidates(project)
      {
        id: project.id,
        source_url: project.source_url,
        source_username: project.source_username,
        created_at: project.created_at.iso8601,
        candidate_count: candidates.size,
        candidates: candidates.map { |candidate| candidate_json(candidate) }
      }
    end

    def project_summary_json(project)
      candidates = reviewable_candidates(project)
      {
        id: project.id,
        source_url: project.source_url,
        source_username: project.source_username,
        created_at: project.created_at.iso8601,
        candidate_count: candidates.size,
        pending_count: candidates.count { |candidate| candidate.review_status != 'added' }
      }
    end

    def reviewable_candidates(project)
      project.instagram_candidate_people.reject { |candidate| existing_tree_person?(candidate) }
    end

    def existing_tree_person?(candidate)
      return true if candidate.person_id.present?

      existing_tree_instagram_usernames.include?(candidate.username.downcase)
    end

    def existing_tree_instagram_usernames
      @existing_tree_instagram_usernames ||=
        Person.with_instagram.pluck(:instagram_urls).flatten.filter_map do |url|
          Instagram::Profile.new(url).username.downcase
        rescue Instagram::Profile::Error
          nil
        end
    end

    def candidate_json(candidate)
      candidate_identity(candidate).merge(candidate_review(candidate)).merge(candidate_photo(candidate))
    end

    def candidate_identity(candidate)
      {
        id: candidate.id,
        username: candidate.username,
        first_name: candidate.first_name,
        last_name: candidate.last_name,
        profile_url: "https://www.instagram.com/#{candidate.username}/"
      }
    end

    def candidate_review(candidate)
      {
        review_status: candidate.review_status,
        review_reason: candidate.review_reason,
        face_distance: candidate.face_distance,
        matched_person: matched_person_json(candidate.matched_person),
        person_uuid: candidate.person&.uuid
      }
    end

    def candidate_photo(candidate)
      { profile_pic_url: candidate.profile_pic_url, photo_url: candidate_photo_url(candidate) }
    end

    def candidate_photo_url(candidate)
      return unless candidate.profile_photo.attached?

      Rails.application.routes.url_helpers.rails_blob_path(candidate.profile_photo, only_path: true)
    end

    def matched_person_json(person)
      return unless person

      { uuid: person.uuid, name: person.display_name, avatar_url: person.decorate.avatar_url }
    end
  end
end
