# frozen_string_literal: true

module Api
  class AlbumsController < BaseController
    include PhotoSerialization
    include PersonAssignment

    before_action :load_person, if: -> { params.key?(:person_id) }

    rescue_from ActiveRecord::RecordNotFound do
      render json: { error: 'Person or album not found.' }, status: :not_found
    end

    def index
      no_store
      render json: albums.order(id: :desc).includes(photos: Photo::GALLERY_INCLUDES).map { |album| album_json(album) }
    end

    def create
      album = albums.create!(params.permit(:title))
      render json: album_json(album), status: :created
    end

    def update
      album = albums.find(params[:id])
      album.update!(with_person_assignment(params.require(:album).permit(:title, :person_id)))
      render json: album_json(album)
    end

    def destroy
      album = albums.find(params[:id])
      params[:with_photos] == 'true' ? album.destroy_with_photos! : album.destroy_keeping_photos!
      head :no_content
    end

    private

    def albums = @person&.albums || Album.unassigned

    def load_person
      @person = Person.not_deleted.find_by!(uuid: params[:person_id])
    end

    def album_json(album)
      {
        id: album.id, title: album.title, facebook_url: album.facebook_url,
        photos: album.photos.sort_by(&:id).map { |photo| photo_json(photo) }
      }
    end
  end
end
