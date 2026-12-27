# frozen_string_literal: true

class MediaItemDecorator < ApplicationDecorator
  def attributes
    {
      **model.slice(:id, :kind, :title, :body, :created_at).symbolize_keys,
      name: model.display_name,
      file_url: file_path,
      download_url: file_path(disposition: :attachment)
    }
  end

  private

  def file_path(**)
    h.rails_blob_path(model.file, only_path: true, **) if model.file.attached?
  end
end
