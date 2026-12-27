# frozen_string_literal: true

module Api
  class DocumentsController < BaseController
    include OwnerAssignment

    rescue_from ActiveSupport::MessageVerifier::InvalidSignature do
      render json: { error: 'Choose a file to upload.' }, status: :unprocessable_entity
    end

    def index
      no_store
      render json: owned(Document.ungrouped).newest_first.with_details.map { |document| document_json(document) }
    end

    def show
      no_store
      render json: find_document.decorate.details
    end

    def create
      document = documents.new(document_params(:file, :folder))
      copy = document.copy_in_group
      return render json: document_json(copy) if copy

      document.save!
      render json: document_json(document), status: :created
    end

    def update
      document = find_document
      document.update!(document_params)
      render json: document_json(document)
    end

    def destroy
      find_document.destroy!
      head :no_content
    end

    private

    def find_document = Document.find_by!(uuid: params[:id])

    def documents
      params.key?(:document_group_id) ? DocumentGroup.find(params[:document_group_id]).documents : Document
    end

    def document_params(*new_record_keys)
      with_owner_ids(params.require(:document).permit(:title, :description, :person_id, :couple_id, *new_record_keys))
    end

    def document_json(document) = document.decorate.attributes
  end
end
