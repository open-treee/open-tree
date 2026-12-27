# frozen_string_literal: true

module Api
  module Documents
    class FilesController < BaseController
      PLAIN_TEXT = 'text/plain; charset=utf-8'

      def show
        file = Document.find_by!(uuid: params[:document_id]).file
        send_data file.download, filename: file.filename.to_s, type: type_of(file), disposition: :inline
      end

      private

      def type_of(file) = file.blob.text? ? PLAIN_TEXT : file.content_type
    end
  end
end
