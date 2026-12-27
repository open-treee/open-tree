# frozen_string_literal: true

module Api
  module PhotoFaceSerialization
    extend ActiveSupport::Concern

    include PhotoSerialization

    private

    def face_json(face) = { id: face.id, **face.frame }

    def match_json(match)
      photo = match.face.photo
      { face: face_json(match.face), distance: match.distance, likely: match.likely,
        photo: { id: photo.id, image_url: attachment_url(photo.photo), description: photo.description,
                 album_title: photo.album&.title } }
    end

    def suggestion_json(suggestion)
      { face: face_json(suggestion.face), distance: suggestion.distance, tag: tag_json(suggestion.tag) }
    end
  end
end
