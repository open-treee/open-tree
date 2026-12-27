# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ActiveAdmin tree management' do
  let!(:father) do
    FactoryBot.create(:person, first_name: 'Иван', last_name: 'Громов', gender: 'male', birth_date: '1950')
  end
  let!(:child) do
    FactoryBot.create(:person, first_name: 'Пётр', last_name: 'Громов', third_name: 'Иванович', birth_date: '1978')
  end
  let!(:wife) do
    FactoryBot.create(:person, first_name: 'Анна', last_name: 'Громова', maiden_name: 'Ремчук', gender: 'female')
  end

  before do
    Couple.create!(man: child, woman: wife)
    sign_in FactoryBot.create(:admin_user), scope: :admin_user
  end

  it 'shows the tree overview with its gaps and largest families' do
    get tree_overview_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Without a father', people_path(scope: :without_father), 'Громов')
  end

  it 'lists surnames and opens one with its people, connections and suggestions' do
    RecomputeRelativeSuggestionsJob.perform_now

    get surnames_path
    expect(response.body).to include(surnames_path(name: 'громов'), surnames_path(name: 'ремчук'))

    get surnames_path(name: 'громов', relation: 'father')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Spellings: Громов, Громова', 'Patronymic Иванович matches Иван',
                                     accept_relative_suggestion_path(RelativeSuggestion.last))

    get surnames_path(name: 'ремчук')
    expect(response.body).to include('Born with the name, married into another (1)', 'partner of', 'Пётр Громов')
  end

  it 'accepts and rejects suggestions one by one or in a batch' do
    RecomputeRelativeSuggestionsJob.perform_now
    suggestion = RelativeSuggestion.find_by!(person: child, relation: 'father')

    get relative_suggestions_path
    expect(response.body).to include('Пётр Громов', 'Иван Громов</a> (b. 1950)')
    get relative_suggestion_path(suggestion)
    expect(response.body).to include('Side by side', 'Иванович')

    put accept_relative_suggestion_path(suggestion)
    follow_redirect!
    expect(response.body).to include('1 suggestion accepted.')
    expect(child.reload.father).to eq(father)

    put accept_relative_suggestion_path(suggestion)
    follow_redirect!
    expect(response.body).to include('This suggestion was already reviewed.')

    other = RelativeSuggestion.create!(person: wife, candidate: father, relation: 'father', score: 50)
    post batch_action_relative_suggestions_path, params: { batch_action: 'reject', collection_selection: [other.id] }
    expect(other.reload.status).to eq('rejected')
  end

  it 'queues a search for relatives and shows the job with its activity' do
    expect { post recompute_relative_suggestions_path(surname: 'громов') }
      .to have_enqueued_job(RecomputeRelativeSuggestionsJob).with('громов')
    run = JobRun.last
    expect(response).to redirect_to(background_job_path(run))

    get background_jobs_path
    expect(response.body).to include('RecomputeRelativeSuggestionsJob', 'queued', 'data-auto-refresh')

    run.events.create!(message: 'Checked 2 of 2 people.')
    run.update!(status: 'failed', started_at: 1.minute.ago, finished_at: Time.current, error: 'RuntimeError: boom')
    get background_job_path(run)
    expect(response.body).to include('Checked 2 of 2 people.', 'RuntimeError: boom', retry_background_job_path(run))
    expect(response.body).not_to include('data-auto-refresh')

    expect { post retry_background_job_path(run) }.to have_enqueued_job(RecomputeRelativeSuggestionsJob).with('громов')
  end

  it 'shows possible relatives and siblings on a person and filters people by what is missing' do
    RelativeSuggestion.create!(person: child, candidate: father, relation: 'father', score: 90,
                               reasons: ['Same family name Громов'])
    sister = FactoryBot.create(:person, first_name: 'Мария', last_name: 'Громова', father: child)
    brother = FactoryBot.create(:person, first_name: 'Борис', last_name: 'Громов', father: child)

    get person_path(child)
    expect(response.body).to include('Possible relatives (1)', 'Same family name Громов', surnames_path(name: 'громов'))

    get person_path(sister)
    expect(response.body).to include('Siblings', 'Борис Громов')
    expect(response.body).not_to include('Анна Громова')

    get people_path(scope: :without_father)
    expect(response.body).to include('Иван', 'Анна')
    expect(response.body).not_to include(person_path(brother))
  end
end
