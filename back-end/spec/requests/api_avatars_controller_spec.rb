# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API avatars' do
  include Devise::Test::IntegrationHelpers

  let(:person) { FactoryBot.create(:person) }

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  it 'deletes the avatar and keeps the person' do
    person.avatar.attach(io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'avatar.jpg')

    delete "/api/people/#{person.uuid}/avatar"

    expect(response).to have_http_status :ok
    expect(response.parsed_body['avatar_url']).to be_nil
    expect(person.reload.avatar).not_to be_attached
    expect(ActiveStorage::Blob.count).to eq 0
  end

  it 'succeeds for a person without an avatar' do
    delete "/api/people/#{person.uuid}/avatar"

    expect(response).to have_http_status :ok
  end
end
