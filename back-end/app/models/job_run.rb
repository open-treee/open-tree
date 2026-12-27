# frozen_string_literal: true

# == Schema Information
#
# Table name: job_runs
#
#  id            :integer          not null, primary key
#  arguments     :json             not null
#  error         :text
#  finished_at   :datetime
#  job_class     :string           not null
#  queue_name    :string
#  started_at    :datetime
#  status        :string           default("queued"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  active_job_id :string           not null
#
# Indexes
#
#  index_job_runs_on_active_job_id  (active_job_id) UNIQUE
#  index_job_runs_on_status         (status)
#
class JobRun < ApplicationRecord
  STATUSES = %w[queued running succeeded failed].freeze

  has_many :events, -> { order(:id) }, class_name: 'JobRun::Event', dependent: :delete_all, inverse_of: :job_run

  validates :job_class, presence: true
  validates :active_job_id, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }

  STATUSES.each { |status| scope status, -> { where(status:) } }

  def self.enqueued!(job)
    for_job(job)
  end

  def self.track(job)
    run = for_job(job)
    run.update!(status: 'running', started_at: Time.current, finished_at: nil, error: nil)
    yield
    run.update!(status: 'succeeded', finished_at: Time.current)
  rescue StandardError => e
    run&.update!(status: 'failed', finished_at: Time.current, error: "#{e.class}: #{e.message}")
    raise
  end

  # The async adapter may start a job before its enqueue callback runs, so either side can create the run.
  def self.for_job(job)
    find_or_create_by!(active_job_id: job.job_id) do |run|
      run.job_class = job.class.name
      run.queue_name = job.queue_name
      run.arguments = ActiveJob::Arguments.serialize(job.arguments)
    end
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    find_by!(active_job_id: job.job_id)
  end
  private_class_method :for_job

  def finished?
    finished_at.present?
  end

  def duration
    return unless started_at

    (finished_at || Time.current) - started_at
  end

  def last_event
    events.last
  end

  # Enqueues the same job with the same arguments again.
  def retry!
    job_class.safe_constantize.tap do |klass|
      raise ArgumentError, "#{job_class} is not a job of this app." unless klass.is_a?(Class) && klass < ApplicationJob
    end.perform_later(*ActiveJob::Arguments.deserialize(arguments))
  end
end
