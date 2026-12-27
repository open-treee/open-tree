# frozen_string_literal: true

module Api
  class PendingPeopleController < BaseController
    rescue_from ActiveRecord::RecordNotFound do
      render json: { error: 'This person is no longer in the review queue.' }, status: :not_found
    end

    rescue_from Person::AssignInstagram::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    rescue_from Person::AssignInstagram::AlreadyAssigned do |error|
      render json: { error: error.message }, status: :conflict
    end

    def index
      no_store
      candidates = PendingPerson.awaiting_review.with_attached_avatar.order(:id)
      render json: {
        candidates: candidates.map { |candidate| candidate_json(candidate) },
        csrf_token: form_authenticity_token
      }
    end

    def matches
      candidate = PendingPerson.awaiting_review.find(params[:id])
      excluded = params.permit(exclude: [])[:exclude].to_a
      people = PendingPerson::TreeMatches.new(candidate).find(params[:stage], excluding: excluded)
      render json: people.map { |person| person.decorate.search_attributes }
    end

    def update
      candidate = PendingPerson.transaction do
        PendingPerson.awaiting_review.lock.find(params[:id]).tap do |record|
          record.update!(params.require(:pending_person).permit(:first_name, :last_name, :gender))
        end
      end
      render json: candidate_json(candidate)
    end

    def approve
      gender = params[:gender]
      unless Person::GENDERS.include?(gender)
        return render json: { error: 'Choose male or female to approve this person.' }, status: :unprocessable_entity
      end

      PendingPerson.awaiting_review.find(params[:id]).approve!(gender:)
      head :no_content
    end

    def destroy
      PendingPerson.awaiting_review.find(params[:id]).reject!
      head :no_content
    end

    def assign
      person_uuid = params.permit(:person_uuid)[:person_uuid]
      PendingPerson.awaiting_review.find(params[:id]).assign_to!(person_uuid:)
      head :no_content
    end

    private

    def candidate_json(candidate)
      avatar_url = rails_blob_path(candidate.avatar, only_path: true) if candidate.avatar.attached?
      candidate.as_json(only: %i[id first_name last_name gender instagram_url]).merge(avatar_url:)
    end
  end
end
