# frozen_string_literal: true

class DocumentGroupDecorator < OwnedDecorator
  def attributes
    { **summary, documents: model.documents.sort_by(&:id).map { |document| document.decorate.attributes } }
  end

  def search_result = { **summary, kind: 'group', name: model.title }

  private

  def summary = { **model.slice(:id, :title, :description, :created_at).symbolize_keys, owner: }
end
