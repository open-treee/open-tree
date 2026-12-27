# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Odnoklassniki profiles' do
  include Devise::Test::IntegrationHelpers

  let(:link) { 'https://ok.ru/profile/500000000001' }
  let(:person) { FactoryBot.create(:person) }

  def stub_profile(**attributes)
    profile = instance_double(Odnoklassniki::Profile, url: link, **attributes)
    allow(Odnoklassniki::Profile).to receive(:load).with(link).and_return(profile)
  end

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'returns the name and link to fill in a new person' do
      stub_profile(first_name: 'Анна', last_name: 'Петрова')

      get '/api/odnoklassniki_profile', params: { url: link }

      expect(response.parsed_body).to eq('url' => link, 'first_name' => 'Анна', 'last_name' => 'Петрова')
    end

    it 'reports a link that cannot be read' do
      get '/api/odnoklassniki_profile', params: { url: 'https://ok.ru/group/1' }

      expect(response).to have_http_status :unprocessable_entity
      expect(response.parsed_body['error']).to include 'Odnoklassniki profile link'
    end

    it 'saves the profile photo as the avatar' do
      photo = { io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'odnoklassniki-500000000001' }
      stub_profile(photo:)

      post "/api/people/#{person.uuid}/odnoklassniki_avatar", params: { url: link }

      expect(response).to have_http_status :ok
      expect(person.reload.avatar.filename.to_s).to eq 'odnoklassniki-500000000001'
    end

    it 'keeps the avatar when the photo cannot be loaded' do
      allow(Odnoklassniki::Profile).to receive(:load)
        .and_raise(Odnoklassniki::Profile::Error, Odnoklassniki::Profile::NO_PHOTO)

      post "/api/people/#{person.uuid}/odnoklassniki_avatar", params: { url: link }

      expect(response).to have_http_status :unprocessable_entity
      expect(person.reload.avatar).not_to be_attached
    end

    it 'saves the links of a person' do
      patch "/api/people/#{person.uuid}", params: { person: { odnoklassniki_urls: [link] } }, as: :json

      expect(response.parsed_body['odnoklassniki_urls']).to eq [link]
      expect(person.reload.odnoklassniki_urls).to eq [link]
    end
  end

  it 'requires an admin' do
    get '/api/odnoklassniki_profile', params: { url: link }

    expect(response).to have_http_status :unauthorized
  end
end
