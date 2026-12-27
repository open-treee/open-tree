# frozen_string_literal: true

class DocumentDecorator < OwnedDecorator
  LINK_LIFETIME = 1.day

  def attributes
    {
      **model.slice(:title, :description, :folder, :created_at).symbolize_keys,
      id: model.uuid,
      name: model.display_name,
      group: model.document_group&.slice(:id, :title),
      owner:,
      **file_attributes
    }
  end

  def details = { **attributes, owner: owner(model.document_group || model) }

  def search_result = { **attributes, kind: 'document' }

  private

  def file_attributes
    file = model.file
    { file_url: file_path, download_url: file_path(disposition: :attachment), filename: file.filename.to_s,
      content_type: file.content_type, file_size: h.number_to_human_size(file.byte_size) }
  end

  def file_path(**)
    h.rails_blob_path(model.file, only_path: true, expires_in: LINK_LIFETIME, **)
  end
end
