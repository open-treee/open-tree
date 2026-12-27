# frozen_string_literal: true

module Api
  class FacebookProfilesController < BaseController
    rescue_from Facebook::Profile::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def show
      link = params.require(:url)
      owner = Person.not_deleted.by_facebook_id[Facebook::Profile.id_for(link)]
      return render json: Facebook::Profile.load(link) unless owner

      render json: { error: "This Facebook profile is already in the tree: #{owner.display_name}." }, status: :conflict
    end
  end
end
