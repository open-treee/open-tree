# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Facebook profiles' do
  include Devise::Test::IntegrationHelpers

  let(:link) { 'https://www.facebook.com/anna.petrova' }

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'returns the name and link to fill in a new person' do
      profile = { url: link, first_name: 'Анна', last_name: 'Петрова' }
      allow(Facebook::Profile).to receive(:load).with(link).and_return(profile)

      get '/api/facebook_profile', params: { url: link }

      expect(response.parsed_body).to eq(profile.stringify_keys)
    end

    it 'names the person who already has this profile' do
      FactoryBot.create(:person, first_name: 'Анна', last_name: 'Ландышева', facebook_urls: [link])

      get '/api/facebook_profile', params: { url: "#{link}?ref=1" }

      expect(response).to have_http_status :conflict
      expect(response.parsed_body['error']).to include 'Анна Ландышева'
    end

    it 'reports a link that is not a profile' do
      get '/api/facebook_profile', params: { url: 'https://www.facebook.com/groups/12345' }

      expect(response).to have_http_status :unprocessable_entity
      expect(response.parsed_body['error']).to eq Facebook::Profile::INVALID_LINK
    end
  end

  it 'requires an admin' do
    get '/api/facebook_profile', params: { url: link }

    expect(response).to have_http_status :unauthorized
  end
end
