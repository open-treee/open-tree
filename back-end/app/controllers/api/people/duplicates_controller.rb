# frozen_string_literal: true

module Api
  module People
    class DuplicatesController < BaseController
      rescue_from ActiveModel::ValidationError do |error|
        render json: { error: error.model.errors.full_messages.to_sentence }, status: :unprocessable_entity
      end

      def destroy
        Person::Merge.new(person_a: @person, person_b: duplicate, choices:).merge!
        head :no_content
      end

      private

      def duplicate = Person.not_deleted.where.not(id: @person).find_by!(uuid: params[:id])

      def choices
        params.fetch(:choices, {}).permit(*Person::Merge::MERGE_FIELDS).to_h
      end
    end
  end
end
