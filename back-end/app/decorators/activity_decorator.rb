# frozen_string_literal: true

class ActivityDecorator < ApplicationDecorator
  def attributes
    {
      **model.slice(:id, :action, :subject_type, :subject_name).symbolize_keys,
      created_at: model.created_at.iso8601,
      admin_user: admin_user_name,
      person: person_attributes,
      changes: model.changeset.map { |field, (from, to)| { field:, from:, to: } }
    }
  end

  private

  def admin_user_name
    admin_user = model.admin_user
    admin_user && [admin_user.first_name, admin_user.last_name].compact_blank.join(' ').presence
  end

  def person_attributes
    person = model.person
    person && { id: person.uuid, name: person.display_name, deleted: person.deleted?,
                avatar_url: person.decorate.avatar_url }
  end
end
