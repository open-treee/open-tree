# frozen_string_literal: true

module Api
  class AuthorsController < BaseController
    include PhotoSerialization

    def index
      no_store
      authors = Author.with_attached_avatar.where(person: nil).order(:first_name, :last_name, :id)
      render json: authors.map { |author| author_json(author) }
    end
  end
end
