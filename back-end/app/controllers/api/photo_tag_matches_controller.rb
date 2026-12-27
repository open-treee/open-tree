# frozen_string_literal: true

module Api
  class PhotoTagMatchesController < BaseController
    include PhotoFaceSerialization

    PAGE_SIZE = 60

    before_action { @tag = Photo.find(params[:photo_id]).tags.find(params[:tag_id]) }

    def index
      no_store
      matches = PhotoFace::Matches.new(@tag.identity)
      render json: { examples: matches.examples.size, total: matches.total,
                     matches: matches.first(PAGE_SIZE).map { |match| match_json(match) } }
    end

    def create
      tags = PhotoTag.transaction do
        PhotoFace.unsigned.find(Array(params.require(:face_ids))).map { |face| face.sign!(@tag.identity) }
      end
      render json: tags.map { |tag| tag_json(tag) }, status: :created
    end
  end
end
