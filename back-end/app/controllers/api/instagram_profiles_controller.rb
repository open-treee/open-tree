# frozen_string_literal: true

module Api
  class InstagramProfilesController < BaseController
    rescue_from Instagram::Profile::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def show
      profile = Instagram::Profile.load(params.require(:url))
      render json: { url: profile.url, first_name: profile.first_name, last_name: profile.last_name,
                     city: profile.city }
    end
  end
end
