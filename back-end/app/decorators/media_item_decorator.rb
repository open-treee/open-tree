# frozen_string_literal: true

class MediaItemDecorator < ApplicationDecorator
  def attributes
    {
      **model.slice(:id, :kind, :title, :body, :created_at).symbolize_keys,
      name: model.display_name,
      file_url: file_path,
      download_url: file_path(disposition: :attachment),
      **file_details
    }
  end

  private

  def file_details
    return {} unless model.file.attached?

    { filename: model.file.filename.to_s, content_type: model.file.content_type,
      file_size: h.number_to_human_size(model.file.byte_size) }
  end

  def file_path(**)
    h.rails_blob_path(model.file, only_path: true, **) if model.file.attached?
  end
end
