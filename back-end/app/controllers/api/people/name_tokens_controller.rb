# frozen_string_literal: true

module Api
  module People
    class NameTokensController < Api::BaseController
      before_action :find_person

      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: 'This person is no longer in the family tree.' }, status: :not_found
      end

      def index
        no_store
        render json: { name_tokens: token_keys, csrf_token: form_authenticity_token }
      end

      def create
        keys = Person::NameToken.keys_for(params.permit(:names)[:names]).uniq
        if keys.empty?
          return render json: { error: 'Enter at least one name.' }, status: :unprocessable_entity
        end

        @person.with_lock do
          raise ActiveRecord::RecordNotFound if @person.deleted?

          keys.each { |key| @person.name_tokens.manual.find_or_create_by!(key:) }
        end

        render json: { name_tokens: token_keys }
      end

      private

      def find_person
        @person = Person.not_deleted.find_by!(uuid: params[:person_id])
      end

      def token_keys
        @person.name_tokens.manual.order(:key).pluck(:key)
      end
    end
  end
end
