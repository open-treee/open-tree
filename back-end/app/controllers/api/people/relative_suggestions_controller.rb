# frozen_string_literal: true

module Api
  module People
    # Possible parents and siblings of one person, to accept or reject from the tree.
    class RelativeSuggestionsController < Api::BaseController
      DECISIONS = { 'accepted' => :accept!, 'rejected' => :reject! }.freeze

      before_action :find_person

      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: 'This suggestion is no longer available.' }, status: :not_found
      end

      rescue_from RelativeSuggestion::InvalidSuggestion, ActiveRecord::RecordInvalid do |error|
        render json: { error: error.message }, status: :unprocessable_entity
      end

      def index
        no_store
        render json: { relative_suggestions: suggestions_json, csrf_token: form_authenticity_token }
      end

      def update
        decision = DECISIONS[params[:status]]
        return render json: { error: 'Choose accepted or rejected.' }, status: :unprocessable_entity unless decision

        @person.relative_suggestions.find(params[:id]).public_send(decision)
        render json: { relative_suggestions: suggestions_json }
      end

      private

      def find_person
        @person = Person.not_deleted.find_by!(uuid: params[:person_id])
      end

      def suggestions_json
        @person.relative_suggestions.pending.where(candidate: Person.not_deleted)
               .includes(candidate: { avatar_attachment: :blob }).order(score: :desc).map do |suggestion|
          candidate = suggestion.candidate
          { id: suggestion.id, relation: suggestion.relation, score: suggestion.score, reasons: suggestion.reasons,
            candidate: { id: candidate.uuid, name: candidate.display_name, birth_date: candidate.birth_date,
                         avatar_url: candidate.decorate.avatar_url } }
        end
      end
    end
  end
end
