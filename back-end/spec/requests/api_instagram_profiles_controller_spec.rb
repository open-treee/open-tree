# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Instagram profiles' do
  include Devise::Test::IntegrationHelpers

  let(:profile) do
    instance_double(Instagram::Profile, url: 'https://www.instagram.com/anna/',
                                        first_name: 'Anna', last_name: 'Ivanova', city: 'Odesa')
  end

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'returns the name, city and link to fill in a new person' do
      allow(Instagram::Profile).to receive(:load).with('https://instagram.com/anna').and_return(profile)

      get '/api/instagram_profile', params: { url: 'https://instagram.com/anna' }

      expect(response.parsed_body).to eq(
        'url' => 'https://www.instagram.com/anna/', 'first_name' => 'Anna', 'last_name' => 'Ivanova',
        'city' => 'Odesa'
      )
    end

    it 'reports a link that cannot be read' do
      error = Instagram::Profile::Error.new('Enter an Instagram profile link.')
      allow(Instagram::Profile).to receive(:load).and_raise(error)

      get '/api/instagram_profile', params: { url: 'https://example.com/anna' }

      expect(response).to have_http_status :unprocessable_entity
      expect(response.parsed_body['error']).to eq 'Enter an Instagram profile link.'
    end
  end

  it 'requires an admin' do
    get '/api/instagram_profile', params: { url: 'https://instagram.com/anna' }

    expect(response).to have_http_status :unauthorized
  end
end
