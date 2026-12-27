# frozen_string_literal: true

module Api
  class DocumentSearchesController < BaseController
    SEARCH_LIMIT = 50

    def show
      no_store
      found = matching(DocumentGroup).with_owner + matching(Document).with_details.includes(:document_group)
      render json: found.first(SEARCH_LIMIT).map { |record| record.decorate.search_result }
    end

    private

    def matching(records) = records.search(params[:q].to_s).newest_first.limit(SEARCH_LIMIT)
  end
end
