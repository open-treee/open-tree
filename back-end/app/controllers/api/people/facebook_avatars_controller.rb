# frozen_string_literal: true

module Api
  module People
    class FacebookAvatarsController < BaseController
      rescue_from Facebook::Profile::Error do |error|
        render json: { error: error.message }, status: :unprocessable_entity
      end

      def create
        @person.avatar.attach(Facebook::Profile.photo(params.require(:url)))
        render json: @person.decorate.attributes
      end
    end
  end
end
