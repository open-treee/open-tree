# frozen_string_literal: true

module Api
  module People
    class ProfilesController < BaseController
      def show
        no_store
        render json: Person::Profile.new(@person).to_h
      end
    end
  end
end
