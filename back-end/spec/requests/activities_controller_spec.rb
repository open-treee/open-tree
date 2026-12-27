# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::Activities' do
  let(:admin_user) { FactoryBot.create(:admin_user, first_name: 'Olga', last_name: 'Petrova') }

  before { sign_in admin_user, scope: :admin_user }

  it 'lists what was added and changed, newest first' do
    person = FactoryBot.create(:person, first_name: 'Ivan')
    patch api_person_path(person.uuid), params: { person: { first_name: 'Ivan II' } }

    get api_activities_path

    expect(response.parsed_body['activities'].first).to include(
      'action' => 'updated', 'subject_type' => 'Person', 'subject_name' => 'Ivan II', 'admin_user' => 'Olga Petrova',
      'person' => a_hash_including('id' => person.uuid, 'name' => 'Ivan II'),
      'changes' => [{ 'field' => 'first_name', 'from' => 'Ivan', 'to' => 'Ivan II' }]
    )
    expect(response.parsed_body['next_before']).to be_nil
  end

  it 'filters by action and subject' do
    person = FactoryBot.create(:person)
    person.update!(last_name: 'New')

    get api_activities_path, params: { action_type: 'created', subject_type: 'Person' }

    expect(response.parsed_body['activities'].pluck('action')).to eq ['created']
  end

  it 'shows one person with their couples and photos' do
    couple = FactoryBot.create(:couple)
    Photo.create!(person: couple.woman, description: 'Wedding')
    FactoryBot.create(:person, first_name: 'Stranger')

    get api_person_activities_path(couple.woman.uuid)

    expect(response.parsed_body['activities'].pluck('subject_type'))
      .to contain_exactly('Person', 'Couple', 'Photo')
  end

  it 'answers 404 for an unknown person' do
    get api_person_activities_path('missing')

    expect(response).to have_http_status(:not_found)
  end

  it 'needs a signed-in admin' do
    sign_out :admin_user
    get api_activities_path

    expect(response).to have_http_status(:unauthorized)
  end
end
