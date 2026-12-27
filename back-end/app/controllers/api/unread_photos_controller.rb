# frozen_string_literal: true

module Api
  class UnreadPhotosController < BaseController
    include PhotoSerialization

    BATCH_SIZE = 20

    def index
      no_store
      unread = Photo.faces_unread
      render json: { total: Photo.joins(:photo_attachment).count, unread: unread.count,
                     unread_in_albums: unread.where.not(album_id: nil).count,
                     photos: batch(unread).map { |photo| { id: photo.id, image_url: attachment_url(photo.photo) } } }
    end

    private

    def batch(photos) = photos.albums_first.limit(BATCH_SIZE).includes(photo_attachment: :blob)
  end
end
