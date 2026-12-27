# frozen_string_literal: true

module Api
  class PhotoBacksController < BaseController
    include PhotoSerialization

    before_action { @photo = Photo.find(params[:photo_id]) }

    rescue_from ImageUpload::InvalidImage do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def create
      @photo.update!(back: ImageUpload.call(params[:back]))
      render json: { back_url: attachment_url(@photo.back) }, status: :created
    end

    def destroy
      @photo.back.purge
      head :no_content
    end
  end
end
