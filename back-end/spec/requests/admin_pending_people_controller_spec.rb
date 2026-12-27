require 'rails_helper'

RSpec.describe 'ActiveAdmin pending people' do
  let(:candidate) { FactoryBot.create(:pending_person, first_name: nil, gender: nil) }

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  it 'lets an admin review, correct and approve a candidate' do
    candidate_url = candidate.instagram_url
    get pending_people_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(candidate_url, 'data-action="approve"', 'data-action="reject"')

    get pending_person_path(candidate)
    expect(response.body).to include(candidate_url, approve_pending_person_path(candidate))

    get edit_pending_person_path(candidate)
    expect(response).to have_http_status(:ok)

    patch pending_person_path(candidate), params: { pending_person: { first_name: 'Анна', gender: 'female' } }
    expect(candidate.reload).to have_attributes(first_name: 'Анна', gender: 'female')

    post approve_pending_person_path(candidate)
    expect(response).to redirect_to(pending_people_path)
    person = Person.find_by!(first_name: 'Анна', last_name: candidate.last_name)
    expect(person.instagram_urls).to eq([candidate_url])
    expect(Couple.exists?(woman: person, man: nil)).to be true
    expect(PendingPerson.exists?(candidate.id)).to be false
  end

  it 'approves a batch and keeps candidates that need corrections' do
    first = FactoryBot.create(:pending_person)
    second = FactoryBot.create(:pending_person)

    post batch_action_pending_people_path,
         params: { batch_action: 'approve', collection_selection: [first.id, candidate.id, second.id] }

    follow_redirect!
    expect(response.body).to include('2 candidates added to the tree.', '1 candidate kept for review.')
    expect(PendingPerson.awaiting_review).to contain_exactly(candidate)
  end

  it 'keeps rejected candidates out of the review queue' do
    second = FactoryBot.create(:pending_person)

    delete reject_pending_person_path(candidate)
    expect(response).to redirect_to(pending_people_path)

    post batch_action_pending_people_path,
         params: { batch_action: 'reject', collection_selection: [candidate.id, second.id] }

    follow_redirect!
    expect(response.body).to include('1 candidate rejected.', '1 candidate skipped')
    expect(PendingPerson.awaiting_review).to be_empty
    expect(candidate.reload.rejected_at).to be_present
    expect(second.reload.rejected_at).to be_present
  end

  it 'enqueues discovery from the review page' do
    allow(Instagram::FollowGraph).to receive(:profile_directory!).and_return(Dir.tmpdir)

    expect { post discover_pending_people_path }.to have_enqueued_job(Instagram::DiscoverPeopleJob)
    expect(response).to redirect_to(pending_people_path)
  end

  it 'shows why discovery cannot start instead of queueing a scan that would fail' do
    reason = 'Chrome is already running with the Instagram profile.'
    allow(Instagram::FollowGraph).to receive(:profile_directory!).and_raise(Instagram::FollowGraph::Error, reason)

    expect { post discover_pending_people_path }.not_to have_enqueued_job(Instagram::DiscoverPeopleJob)
    follow_redirect!
    expect(response.body).to include(reason)
  end

  it 'requires an admin for the queue and its discovery action' do
    sign_out :admin_user

    get pending_people_path
    expect(response).to redirect_to(new_admin_user_session_path)
    expect { post discover_pending_people_path }.not_to have_enqueued_job(Instagram::DiscoverPeopleJob)
  end
end
