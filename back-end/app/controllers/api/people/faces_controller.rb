# frozen_string_literal: true

module Api
  module People
    class FacesController < BaseController
      def update
        checksum = params.require(:face).require(:avatar_checksum)
        if @person.record_face!(checksum:, descriptor: params[:face][:descriptor])
          head :no_content
        else
          render json: { error: 'The photo has changed.' }, status: :conflict
        end
      end
    end
  end
end
