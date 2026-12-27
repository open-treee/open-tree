# frozen_string_literal: true

module Api
  class DocumentsController < BaseController
    rescue_from ActiveSupport::MessageVerifier::InvalidSignature do
      render json: { error: 'Choose a file to upload.' }, status: :unprocessable_entity
    end

    def index
      no_store
      render json: documents.newest_first.with_details.map { |document| document_json(document) }
    end

    def create
      document = Document.create!(document_params(:file))
      render json: document_json(document), status: :created
    end

    def update
      document = Document.find(params[:id])
      document.update!(document_params)
      render json: document_json(document)
    end

    def destroy
      Document.find(params[:id]).destroy!
      head :no_content
    end

    private

    def documents
      return Document.of_person_and_families(Person.find_by!(uuid: params[:person_id])) if params.key?(:person_id)
      return Couple.find_by!(uuid: params[:couple_id]).documents if params.key?(:couple_id)

      Document.all
    end

    def document_params(*file)
      attributes = params.require(:document).permit(:title, :description, :person_id, :couple_id, *file)
      { person_id: Person, couple_id: Couple }.each do |key, owner|
        attributes[key] = owner.find_by!(uuid: attributes[key]).id if attributes[key].present?
      end
      attributes
    end

    def document_json(document) = document.decorate.attributes
  end
end
