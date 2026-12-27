# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Instagram avatars' do
  include Devise::Test::IntegrationHelpers

  let(:person) { FactoryBot.create(:person, instagram_urls: %w[https://www.instagram.com/anna_old/ https://www.instagram.com/anna/]) }

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  it 'saves the Instagram profile photo as the avatar' do
    photo = { io: StringIO.new('photo'), filename: 'instagram-anna.jpg', content_type: 'image/jpeg' }
    profile = instance_double(Instagram::Profile, photo:)
    allow(Instagram::Profile).to receive(:load).with('https://www.instagram.com/anna/').and_return(profile)

    post "/api/people/#{person.uuid}/instagram_avatar"

    expect(response).to have_http_status :ok
    expect(person.reload.avatar.filename.to_s).to eq 'instagram-anna.jpg'
    expect(response.parsed_body['avatar_url']).to be_present
  end

  it 'takes the photo from the link the request names' do
    photo = { io: StringIO.new('photo'), filename: 'instagram-anna_old.jpg', content_type: 'image/jpeg' }
    profile = instance_double(Instagram::Profile, photo:)
    allow(Instagram::Profile).to receive(:load).with('https://www.instagram.com/anna_old/').and_return(profile)

    post "/api/people/#{person.uuid}/instagram_avatar", params: { url: 'https://www.instagram.com/anna_old/' }

    expect(person.reload.avatar.filename.to_s).to eq 'instagram-anna_old.jpg'
  end

  it 'reports why the photo could not be loaded and keeps the avatar' do
    allow(Instagram::Profile).to receive(:load).and_raise(Instagram::Profile::Error, 'No public photo.')

    post "/api/people/#{person.uuid}/instagram_avatar"

    expect(response).to have_http_status :unprocessable_entity
    expect(response.parsed_body['error']).to eq 'No public photo.'
    expect(person.reload.avatar).not_to be_attached
  end
end
