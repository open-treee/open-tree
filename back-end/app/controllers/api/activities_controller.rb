# frozen_string_literal: true

module Api
  # The changes feed: what was added, changed, deleted or restored, newest first, a page at a time.
  class ActivitiesController < BaseController
    def index
      render json: page(filtered(Activity.all))
    end

    private

    def filtered(activities)
      action, subject_type = params.values_at(:action_type, :subject_type)
      activities = activities.where(action:) if Activity::ACTIONS.include?(action)
      activities = activities.where(subject_type:) if Activity::SUBJECT_TYPES.include?(subject_type)
      activities
    end

    def page(activities)
      entries = activities.page(before: params[:before]).to_a
      { activities: entries.map { |activity| activity.decorate.attributes },
        next_before: (entries.last&.id if entries.size == Activity::PAGE_SIZE) }
    end
  end
end
