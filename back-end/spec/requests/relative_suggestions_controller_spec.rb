# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::People::RelativeSuggestions' do
  let(:father) { FactoryBot.create(:person, first_name: 'Иван', last_name: 'Громов', gender: 'male') }
  let(:child) { FactoryBot.create(:person, first_name: 'Пётр', last_name: 'Громов') }
  let!(:suggestion) do
    RelativeSuggestion.create!(person: child, candidate: father, relation: 'father', score: 70,
                               reasons: ['Same family name Громов'])
  end

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  it 'lists the pending suggestions of a person' do
    get api_person_relative_suggestions_path(child.uuid)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['relative_suggestions']).to contain_exactly(
      a_hash_including('id' => suggestion.id, 'relation' => 'father', 'reasons' => ['Same family name Громов'],
                       'candidate' => a_hash_including('id' => father.uuid, 'name' => 'Иван Громов'))
    )
  end

  it 'accepts a suggestion and fills in the parent' do
    patch api_person_relative_suggestion_path(child.uuid, suggestion), params: { status: 'accepted' }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['relative_suggestions']).to be_empty
    expect(child.reload.father).to eq(father)
  end

  it 'rejects a suggestion and explains a decision it cannot apply' do
    patch api_person_relative_suggestion_path(child.uuid, suggestion), params: { status: 'rejected' }
    expect(suggestion.reload.status).to eq('rejected')

    patch api_person_relative_suggestion_path(child.uuid, suggestion), params: { status: 'accepted' }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body['error']).to eq('This suggestion was already reviewed.')
  end

  it 'requires an admin' do
    sign_out :admin_user

    get api_person_relative_suggestions_path(child.uuid)
    expect(response).to have_http_status(:unauthorized)
  end
end
