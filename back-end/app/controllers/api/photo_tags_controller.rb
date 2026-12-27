# frozen_string_literal: true

module Api
  class PhotoTagsController < BaseController
    include PhotoSerialization
    include PersonAssignment

    before_action { @photo = Photo.find(params[:photo_id]) }

    def create
      attributes = params.require(:tag).permit(:person_id, :name, :x, :y, :width, :height)
      tag = @photo.tags.create!(with_person_assignment(attributes))
      render json: tag_json(tag), status: :created
    end

    def update
      tag = @photo.tags.find(params[:id])
      attributes = params.require(:tag).permit(:person_id, :name)
      tag.update!(with_person_assignment(attributes, name: nil))
      render json: tag_json(tag)
    end

    def destroy
      @photo.tags.find(params[:id]).destroy!
      head :no_content
    end
  end
end
