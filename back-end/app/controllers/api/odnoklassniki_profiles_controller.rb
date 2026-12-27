# frozen_string_literal: true

module Api
  class OdnoklassnikiProfilesController < BaseController
    rescue_from Odnoklassniki::Profile::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def show
      profile = Odnoklassniki::Profile.load(params.require(:url))
      render json: { url: profile.url, first_name: profile.first_name, last_name: profile.last_name }
    end
  end
end
