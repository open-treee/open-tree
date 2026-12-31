# frozen_string_literal: true

module Api
  class PhotosController < BaseController
    include PhotoSerialization
    include PersonAssignment

    before_action :load_person, if: -> { request.path_parameters.key?(:person_id) }
    before_action :load_album, if: -> { request.path_parameters.key?(:album_id) }

    rescue_from ImageUpload::InvalidImage, Facebook::PhotoDownload::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    rescue_from ActiveRecord::RecordNotFound do
      render json: { error: 'Person or photo not found.' }, status: :not_found
    end

    def index
      no_store
      render json: photos.for_gallery.order(id: :desc).map { |photo| photo_json(photo) }
    end

    def create
      return render json: photo_json(repeated_photo) if repeated_photo

      image = Facebook::PhotoDownload.call(params[:facebook_url]) if params[:facebook_url].present?
      photo = Photo.transaction do
        blob = image ? ImageUpload.from_io(image) : ImageUpload.call(params[:photo])
        photos.create!(photo: blob)
      end
      render json: photo_json(photo), status: :created
    end

    def update
      photo = photos.find(params[:id])
      photo.update!(with_person_assignment(params.require(:photo).permit(:description, :person_id), album: nil))
      render json: photo_json(photo)
    end

    def destroy
      (gallery_photos || Photo).find(params[:id]).destroy!
      head :no_content
    end

    private

    def gallery_photos = (@album || @person)&.photos

    def photos = gallery_photos || Photo.unassigned

    def repeated_photo
      upload = params[:photo]
      @repeated_photo ||= photos.with_file(upload.path).first if upload.is_a?(ActionDispatch::Http::UploadedFile)
    end

    def load_person
      @person = Person.not_deleted.find_by!(uuid: request.path_parameters[:person_id])
    end

    def load_album
      @album = (@person&.albums || Album.unassigned).find(request.path_parameters[:album_id])
    end
  end
end
