# frozen_string_literal: true

# Every job leaves a JobRun with its status and activity, shown on the Background Jobs page.
class ApplicationJob < ActiveJob::Base
  after_enqueue { |job| JobRun.enqueued!(job) }
  around_perform { |job, block| JobRun.track(job, &block) }

  def log_activity(message)
    logger.info("[#{self.class.name}] #{message}")
    JobRun.find_by(active_job_id: job_id)&.events&.create!(message:)
  end
end
