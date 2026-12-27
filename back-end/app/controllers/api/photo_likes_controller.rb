# frozen_string_literal: true

module Api
  class PhotoLikesController < BaseController
    include PhotoSerialization
    include AuthorAssignment

    before_action { @photo = Photo.find(params[:photo_id]) }

    def index
      no_store
      render json: @photo.likes.for_list.map { |like| like_json(like) }
    end

    def create
      attributes = params.require(:photo_like).permit(:network, :reaction, *AUTHOR_FIELDS)
      like = @photo.likes.build(attributes.slice(:network, :reaction))
      save_with_author!(like, attributes)
      render json: like_json(like), status: :created
    end

    def destroy
      @photo.likes.find(params[:id]).destroy!
      head :no_content
    end

    private

    def like_json(like)
      like.slice(:id, :network, :reaction).merge(author: author_json(like.author))
    end
  end
end
