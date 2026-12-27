# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RecomputeRelativeSuggestionsJob do
  it 'records its run and activity for the Background Jobs page' do
    FactoryBot.create(:person, first_name: 'Иван', last_name: 'Громов', gender: 'male', birth_date: '1950')
    FactoryBot.create(:person, first_name: 'Пётр', last_name: 'Громов', third_name: 'Иванович', birth_date: '1978')

    expect { described_class.perform_now('Громова') }.to change(RelativeSuggestion.pending, :count).by(1)

    run = JobRun.last
    expect(run).to have_attributes(job_class: described_class.name, status: 'succeeded', arguments: ['Громова'])
    expect(run.events.map(&:message)).to eq(['Checking 2 people with a missing parent named Громова.',
                                             'Checked 2 of 2 people.', 'Saved 1 suggestion to review (1 father).'])
  end

  it 'records a failure with its error' do
    allow(RelativeSuggestion::Finder).to receive(:new).and_raise(ArgumentError, 'broken')

    expect { described_class.perform_now }.to raise_error(ArgumentError)
    expect(JobRun.last).to have_attributes(status: 'failed', error: 'ArgumentError: broken')
  end

  it 'records a queued run when enqueued' do
    job = described_class.perform_later('Громова')

    expect(JobRun.find_by!(active_job_id: job.job_id)).to have_attributes(status: 'queued', arguments: ['Громова'])
  end
end
