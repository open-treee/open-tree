# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Instagram photos' do
  include Devise::Test::IntegrationHelpers

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'returns the profile photo' do
      photo = { io: StringIO.new('photo'), filename: 'instagram-anna.jpg', content_type: 'image/jpeg' }
      profile = instance_double(Instagram::Profile, photo:)
      allow(Instagram::Profile).to receive(:load).with('https://instagram.com/anna').and_return(profile)

      get '/api/instagram_photo', params: { url: 'https://instagram.com/anna' }

      expect(response.body).to eq 'photo'
      expect(response.media_type).to eq 'image/jpeg'
    end

    it 'reports a profile without a photo' do
      error = Instagram::Profile::Error.new('This Instagram profile has no public photo.')
      allow(Instagram::Profile).to receive(:load).and_raise(error)

      get '/api/instagram_photo', params: { url: 'https://instagram.com/anna' }

      expect(response).to have_http_status :unprocessable_entity
      expect(response.parsed_body['error']).to eq 'This Instagram profile has no public photo.'
    end
  end

  it 'requires an admin' do
    get '/api/instagram_photo', params: { url: 'https://instagram.com/anna' }

    expect(response).to have_http_status :unauthorized
  end
end
