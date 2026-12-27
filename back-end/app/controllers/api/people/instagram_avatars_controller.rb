# frozen_string_literal: true

module Api
  module People
    class InstagramAvatarsController < BaseController
      rescue_from Instagram::Profile::Error do |error|
        render json: { error: error.message }, status: :unprocessable_entity
      end

      def create
        @person.avatar.attach(Instagram::Profile.load(params[:url].presence || @person.instagram_urls.last.to_s).photo)
        render json: @person.decorate.attributes
      end
    end
  end
end
