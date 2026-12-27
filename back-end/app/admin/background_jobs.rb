# frozen_string_literal: true

ActiveAdmin.register JobRun, as: 'Background Job' do
  menu label: 'Background jobs', priority: 20
  actions :index, :show
  config.sort_order = 'id_desc'
  config.batch_actions = false

  scope :all, default: true
  scope :running
  scope :queued
  scope :failed
  scope :succeeded

  filter :job_class, as: :select, collection: -> { JobRun.distinct.order(:job_class).pluck(:job_class) }
  filter :created_at, label: 'Queued at'

  action_item :recompute, only: :index do
    button_to 'Find possible relatives', recompute_relative_suggestions_path
  end

  action_item :retry, only: :show, if: -> { resource.finished? } do
    button_to 'Run again', retry_background_job_path(resource)
  end

  member_action :retry, method: :post do
    job = resource.retry!
    run = JobRun.find_by(active_job_id: job.job_id)
    redirect_to run ? resource_path(run) : collection_path, notice: t('background_jobs.retried')
  end

  index do
    id_column
    column(:job) { |run| link_to run.job_class, background_job_path(run) }
    column(:status) { |run| job_status_tag(run) }
    column(:arguments) { |run| run.arguments.join(', ') }
    column('Queued at', :created_at)
    column :started_at
    column(:duration) { |run| distance_of_time_in_words(run.duration) if run.duration }
    column(:last_activity) { |run| run.error.presence || run.last_event&.message }
  end

  show title: proc { |run| "#{run.job_class} ##{run.id}" } do
    attributes_table do
      row(:status) { |run| job_status_tag(run) }
      row :job_class
      row :queue_name
      row(:arguments) { |run| run.arguments.join(', ') }
      row :active_job_id
      row('Queued at', &:created_at)
      row :started_at
      row :finished_at
      row(:duration) { |run| distance_of_time_in_words(run.duration) if run.duration }
      row(:error) { |run| tag.pre(run.error) if run.error }
    end

    panel 'Activity' do
      if resource.events.any?
        table_for resource.events.reverse do
          column(:time) { |event| l(event.created_at, format: :long) }
          column :message
        end
      else
        para resource.finished? ? 'This job logged no activity.' : 'Waiting for the first activity…'
      end
    end
  end
end
