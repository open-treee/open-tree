# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Facebook avatars' do
  include Devise::Test::IntegrationHelpers

  let(:link) { 'https://www.facebook.com/anna.petrova' }
  let(:person) { FactoryBot.create(:person, facebook_urls: [link]) }

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  it 'saves the Facebook profile photo of the link as the avatar' do
    photo = { io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'facebook-anna.petrova' }
    allow(Facebook::Profile).to receive(:photo).with(link).and_return(photo)

    post "/api/people/#{person.uuid}/facebook_avatar", params: { url: link }

    expect(response).to have_http_status :ok
    expect(person.reload.avatar.filename.to_s).to eq 'facebook-anna.petrova'
    expect(person.avatar.content_type).to eq 'image/png'
    expect(response.parsed_body['avatar_url']).to be_present
  end

  it 'reports why the photo could not be loaded and keeps the avatar' do
    allow(Facebook::Profile).to receive(:photo)
      .and_raise(Facebook::Profile::Error, 'This Facebook profile has no public photo.')

    post "/api/people/#{person.uuid}/facebook_avatar", params: { url: link }

    expect(response).to have_http_status :unprocessable_entity
    expect(response.parsed_body['error']).to eq 'This Facebook profile has no public photo.'
    expect(person.reload.avatar).not_to be_attached
  end
end
