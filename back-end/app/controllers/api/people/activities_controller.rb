# frozen_string_literal: true

module Api
  module People
    # One person's history: their own changes, their couples' and their photos'.
    class ActivitiesController < Api::ActivitiesController
      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: 'Person not found.' }, status: :not_found
      end

      private

      def filtered(activities)
        super(activities.for_person(Person.find_by!(uuid: params[:person_id])))
      end
    end
  end
end
