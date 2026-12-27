# frozen_string_literal: true

module Api
  class InstagramPhotosController < BaseController
    rescue_from Instagram::Profile::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def show
      photo = Instagram::Profile.load(params.require(:url)).photo
      send_data photo[:io].read, filename: photo[:filename], type: photo[:content_type], disposition: :inline
    end
  end
end
