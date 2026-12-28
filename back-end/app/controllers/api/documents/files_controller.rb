# frozen_string_literal: true

module Api
  module Documents
    class FilesController < BaseController
      PLAIN_TEXT = 'text/plain; charset=utf-8'

      def show
        file = Document.find_by!(uuid: params[:document_id]).file
        send_file file.blob.service.path_for(file.key), filename: file.filename.to_s, **delivery(file)
      end

      private

      def delivery(file)
        return { type: file.content_type, disposition: :attachment } if params[:disposition] == 'attachment'

        { type: file.blob.text? ? PLAIN_TEXT : file.content_type, disposition: :inline }
      end
    end
  end
end
