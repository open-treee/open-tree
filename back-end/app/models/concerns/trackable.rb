# frozen_string_literal: true

# Writes the changes feed (Activity) when a record is added, changed or destroyed, in the same
# transaction. A model may define activity_name, activity_person_id, activity_action and
# track_activity?. ponytail: update_columns and insert_all skip callbacks, so they are not in the feed.
module Trackable
  extend ActiveSupport::Concern

  IGNORED_ATTRIBUTES = %w[id uuid created_at updated_at created_by_id edited_by_id facebook_likes_count
                          facebook_shares_count faces_read_at].freeze

  included do
    after_create { record_activity('created') if track_activity? }
    after_update do
      changes = activity_changes
      record_activity(activity_action(changes), changes.except('deleted_at')) if changes.any? && track_activity?
    end
    after_destroy { record_activity('deleted') if track_activity? }
  end

  private

  def track_activity? = true

  def activity_action(_changes) = 'updated'

  def activity_name = try(:display_name)

  def activity_person_id = nil

  def activity_changes
    saved_changes.except(*IGNORED_ATTRIBUTES).to_h do |attribute, (from, to)|
      [attribute, [activity_value(attribute, from), activity_value(attribute, to)]]
    end
  end

  # Ids of linked records read as their names, so the feed says "father: Ivan Petrov", not "father_id: 12".
  def activity_value(attribute, value)
    reflection = self.class.reflect_on_all_associations(:belongs_to).find { |each| each.foreign_key == attribute }
    return value unless reflection && value

    record = reflection.klass.find_by(id: value)
    record.try(:display_name) || record.try(:title) || value
  end

  def record_activity(action, changes = {})
    Activity.create!(subject_type: self.class.polymorphic_name, subject_id: id, action:, changeset: changes,
                     subject_name: activity_name.presence || "#{self.class.name} #{id}",
                     person_id: activity_person_id, admin_user: Current.admin_user)
  end
end
