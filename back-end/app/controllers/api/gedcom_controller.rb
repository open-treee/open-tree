# frozen_string_literal: true

module Api
  class GedcomController < BaseController
    skip_before_action :verify_authenticity_token, only: [:import]

    def import
      file = params[:file]
      unless file
        render json: { error: 'No GEDCOM file provided.' }, status: :unprocessable_entity
        return
      end

      created_ids = GedcomImporter.import!(file)
      roots = Couple.where(id: created_ids).includes(:man, :woman).order(:id).select(&:root?).map(&:uuid)
      render json: { root_id: roots.first, root_ids: roots }
    rescue StandardError => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    def export
      couple = Couple.find_by!(uuid: params[:id])
      exporter = GedcomExporter.new(couple)
      send_data exporter.to_gedcom,
                filename: "family-#{couple.uuid}.ged",
                type: 'text/plain'
    end
  end
end
