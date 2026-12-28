# frozen_string_literal: true

module Api
  class DocumentGroupsController < BaseController
    include OwnerAssignment

    def index
      no_store
      render json: owned(DocumentGroup.all).newest_first.with_details.map { |group| group_json(group) }
    end

    def create
      group = DocumentGroup.create!(group_params)
      render json: group_json(group), status: :created
    end

    def update
      group = DocumentGroup.find(params[:id])
      group.update!(group_params)
      render json: group_json(group)
    end

    def destroy
      group = DocumentGroup.find(params[:id])
      params[:with_documents] == 'true' ? group.destroy_with_documents! : group.destroy_keeping_documents!
      head :no_content
    end

    private

    def group_params
      with_owner_ids(params.require(:document_group).permit(:title, :description, :person_id, :couple_id))
    end

    def group_json(group) = group.decorate.attributes
  end
end
