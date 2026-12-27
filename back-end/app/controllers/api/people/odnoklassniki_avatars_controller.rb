# frozen_string_literal: true

module Api
  module People
    class OdnoklassnikiAvatarsController < BaseController
      rescue_from Odnoklassniki::Profile::Error do |error|
        render json: { error: error.message }, status: :unprocessable_entity
      end

      def create
        @person.avatar.attach(Odnoklassniki::Profile.load(params.require(:url)).photo)
        render json: @person.decorate.attributes
      end
    end
  end
end
