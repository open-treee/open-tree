# frozen_string_literal: true

module Api
  module People
    class AvatarsController < BaseController
      def destroy
        @person.avatar.purge
        render json: @person.decorate.attributes
      end
    end
  end
end
