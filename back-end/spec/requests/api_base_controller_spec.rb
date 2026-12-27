# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API errors and sign-in' do
  let(:admin_user) { FactoryBot.create(:admin_user) }

  it 'asks a signed-out client to sign in' do
    get api_admin_users_path

    expect(response).to have_http_status(:unauthorized)
    expect(response.parsed_body).to eq('error' => 'Sign in as an admin.')
  end

  it 'answers a missing record with JSON' do
    sign_in admin_user, scope: :admin_user

    get api_couple_path('missing')

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq('error' => 'Couple not found.')
  end

  it 'answers an invalid relative with JSON' do
    sign_in admin_user, scope: :admin_user
    couple = FactoryBot.create(:couple, man: FactoryBot.create(:person, gender: 'male'))

    params = { person_role: 'man', relationship: 'cousin', person: { first_name: 'Ivan' } }
    post api_couple_relatives_path(couple.uuid), params:, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body['error']).to be_present
  end

  context 'with forgery protection' do
    let(:person) { FactoryBot.create(:person) }

    around do |example|
      previous_setting = ActionController::Base.allow_forgery_protection
      ActionController::Base.allow_forgery_protection = true
      example.run
    ensure
      ActionController::Base.allow_forgery_protection = previous_setting
    end

    it 'asks a signed-out client to sign in before checking the token' do
      post api_person_name_tokens_path(person.uuid), params: { names: 'Ivan' }

      expect(response).to have_http_status(:unauthorized)
    end

    it 'asks a signed-in client without a token to refresh' do
      sign_in admin_user, scope: :admin_user

      post api_person_name_tokens_path(person.uuid), params: { names: 'Ivan' }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body).to eq('error' => 'Refresh the page and try again.')
    end
  end
end
