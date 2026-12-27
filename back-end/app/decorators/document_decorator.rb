# frozen_string_literal: true

class DocumentDecorator < ApplicationDecorator
  LINK_LIFETIME = 1.day

  def attributes
    {
      **model.slice(:id, :title, :description, :created_at).symbolize_keys,
      name: model.display_name,
      owner:,
      **file_attributes
    }
  end

  private

  def file_attributes
    file = model.file
    { file_url: file_path, download_url: file_path(disposition: :attachment), filename: file.filename.to_s,
      content_type: file.content_type, file_size: h.number_to_human_size(file.byte_size) }
  end

  def owner
    return { kind: 'family', **model.couple.decorate.summary } if model.couple
    return unless model.person

    person = model.person.decorate.summary
    { kind: 'person', **person.slice(:id, :name), people: [person] }
  end

  def file_path(**)
    h.rails_blob_path(model.file, only_path: true, expires_in: LINK_LIFETIME, **)
  end
end
