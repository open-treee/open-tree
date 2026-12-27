# frozen_string_literal: true

# == Schema Information
#
# Table name: job_run_events
#
#  id         :integer          not null, primary key
#  message    :text             not null
#  created_at :datetime         not null
#  job_run_id :integer          not null
#
# Indexes
#
#  index_job_run_events_on_job_run_id  (job_run_id)
#
# Foreign Keys
#
#  job_run_id  (job_run_id => job_runs.id) ON DELETE => cascade
#
class JobRun < ApplicationRecord
  class Event < ApplicationRecord
    self.table_name = :job_run_events

    belongs_to :job_run, inverse_of: :events

    validates :message, presence: true
  end
end
