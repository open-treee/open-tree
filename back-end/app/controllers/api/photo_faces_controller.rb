# frozen_string_literal: true

module Api
  class PhotoFacesController < BaseController
    include PhotoFaceSerialization

    before_action { @photo = Photo.find(params[:photo_id]) }

    def index
      no_store
      render json: faces_json
    end

    def create
      @photo.record_faces!(faces_params)
      render json: faces_json, status: :created
    end

    private

    def faces_params
      params.permit(faces: [:x, :y, :width, :height, :pixels, { descriptor: [] }]).fetch(:faces, []).map do |face|
        face.except(:descriptor).merge(numbers: face[:descriptor])
      end
    end

    def faces_json
      { read: @photo.faces_read_at.present?,
        faces: @photo.faces.map { |face| face_json(face) },
        suggestions: PhotoFace::Suggestions.new(@photo).all.map { |suggestion| suggestion_json(suggestion) } }
    end
  end
end
