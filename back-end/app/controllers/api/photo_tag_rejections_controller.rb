# frozen_string_literal: true

module Api
  class PhotoTagRejectionsController < BaseController
    before_action { @tag = Photo.find(params[:photo_id]).tags.find(params[:tag_id]) }

    def create
      PhotoFace.find(params.require(:face_id)).rejections.create_or_find_by!(@tag.identity)
      head :created
    end
  end
end
