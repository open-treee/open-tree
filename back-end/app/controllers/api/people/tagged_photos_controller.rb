# frozen_string_literal: true

module Api
  module People
    class TaggedPhotosController < BaseController
      include PhotoSerialization

      def index
        no_store
        photos = @person.tagged_photos.for_gallery.includes(:person, album: :person).order(id: :desc)
        others = photos.reject { |photo| photo.owner_id == @person.id }
        render json: others.map { |photo| photo_json(photo).merge(owner: owner_json(photo.owner)) }
      end

      private

      def owner_json(person)
        { id: person.uuid, name: person.display_name } if person && !person.deleted?
      end
    end
  end
end
