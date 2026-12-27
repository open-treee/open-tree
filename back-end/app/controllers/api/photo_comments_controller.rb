# frozen_string_literal: true

module Api
  class PhotoCommentsController < BaseController
    include PhotoSerialization
    include AuthorAssignment

    before_action { @photo = Photo.find(params[:photo_id]) }

    def create
      attributes = params.require(:comment).permit(:body, *AUTHOR_FIELDS)
      comment = @photo.comments.build(body: attributes[:body])
      save_with_author!(comment, attributes)
      render json: comment_json(comment), status: :created
    end

    def destroy
      @photo.comments.find(params[:id]).destroy!
      head :no_content
    end
  end
end
