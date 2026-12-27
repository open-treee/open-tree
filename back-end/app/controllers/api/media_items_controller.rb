# frozen_string_literal: true

module Api
  class MediaItemsController < BaseController
    before_action { @person = Person.not_deleted.find_by!(uuid: params[:person_id]) }

    rescue_from ActiveRecord::SubclassNotFound do
      render json: { error: "Choose the kind: #{MediaItem::KINDS.to_sentence}." }, status: :unprocessable_entity
    end

    rescue_from ActiveSupport::MessageVerifier::InvalidSignature do
      render json: { error: 'Choose a file to upload.' }, status: :unprocessable_entity
    end

    def index
      no_store
      render json: @person.media_items.newest_first.with_attached_file.map { |item| item_json(item) }
    end

    def create
      item = @person.media_items.create!(params.require(:media_item).permit(:kind, :title, :body, :file))
      render json: item_json(item), status: :created
    end

    def update
      item = @person.media_items.find(params[:id])
      item.update!(params.require(:media_item).permit(:title, :body))
      render json: item_json(item)
    end

    def destroy
      @person.media_items.find(params[:id]).destroy!
      head :no_content
    end

    private

    def item_json(item) = MediaItemDecorator.new(item).attributes
  end
end
