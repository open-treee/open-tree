# frozen_string_literal: true

module Api
  class InstagramCandidatePeopleController < BaseController
    include InstagramCandidateSerialization

    skip_before_action :verify_authenticity_token
    before_action :find_candidate

    rescue_from InstagramCandidate::AddToTree::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def update
      attributes = review_attributes
      photo = attributes.delete(:profile_photo)
      InstagramCandidatePerson.transaction do
        @candidate.update!(attributes)
        @candidate.profile_photo.attach(photo) if photo
      end
      render json: candidate_json(@candidate)
    rescue ArgumentError, TypeError
      render json: { error: 'The face comparison result is invalid.' }, status: :unprocessable_entity
    end

    def destroy
      @candidate.destroy!
      head :no_content
    end

    def add_to_tree
      save_avatar = ActiveModel::Type::Boolean.new.cast(params[:save_avatar])
      InstagramCandidate::AddToTree.call(@candidate, save_avatar:)
      render json: candidate_json(@candidate.reload)
    end

    private

    def review_attributes
      attributes = candidate_params
      resolve_matched_person(attributes)
      normalize_descriptor(attributes)
      attributes
    end

    def resolve_matched_person(attributes)
      return unless attributes.key?(:matched_person_uuid)

      uuid = attributes.delete(:matched_person_uuid)
      attributes[:matched_person] = Person.find_by!(uuid:) if uuid.present?
      attributes[:matched_person] = nil if uuid.blank?
    end

    def normalize_descriptor(attributes)
      return unless attributes[:face_descriptor]

      attributes[:face_descriptor] = attributes[:face_descriptor].map { |value| Float(value) }
    end

    def candidate_params
      params.require(:candidate).permit(
        :review_status, :review_reason, :face_distance, :matched_person_uuid, :profile_photo, face_descriptor: []
      )
    end

    def find_candidate
      project = current_admin_user.instagram_candidate_projects.find(params[:instagram_candidate_project_id])
      @candidate = project.instagram_candidate_people.find(params[:id])
    end
  end
end
