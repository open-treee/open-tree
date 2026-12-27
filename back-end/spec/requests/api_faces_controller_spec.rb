# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API faces' do
  include Devise::Test::IntegrationHelpers

  let(:descriptor) { Array.new(Person::Face::DESCRIPTOR_SIZE) { |index| index / 1000.0 } }
  let(:person) { FactoryBot.create(:person, first_name: 'Anna') }

  def attach_avatar(record, fixture = 'avatar.jpg')
    record.avatar.attach(io: Rails.root.join('spec/fixtures', fixture).open, filename: fixture)
    record.avatar.blob.checksum
  end

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'lists people with photos, with the fingerprint only for the current photo' do
      checksum = attach_avatar(person)
      person.create_face!(avatar_checksum: checksum, descriptor:)
      stale = FactoryBot.create(:person, first_name: 'Olga')
      stale_checksum = attach_avatar(stale)
      stale.create_face!(avatar_checksum: 'old-photo', descriptor:)
      FactoryBot.create(:person, first_name: 'No photo')
      attach_avatar(FactoryBot.create(:person, first_name: 'Deleted', deleted_at: Time.current))

      get '/api/faces'

      expect(response.parsed_body.map { |face| face.slice('name', 'indexed', 'avatar_checksum', 'descriptor') }).to eq [
        { 'name' => 'Anna', 'indexed' => true, 'avatar_checksum' => checksum, 'descriptor' => descriptor },
        { 'name' => 'Olga', 'indexed' => false, 'avatar_checksum' => stale_checksum, 'descriptor' => nil }
      ]
    end

    it 'saves the fingerprint of the current photo' do
      checksum = attach_avatar(person)

      put "/api/people/#{person.uuid}/face", params: { face: { avatar_checksum: checksum, descriptor: } }, as: :json

      expect(response).to have_http_status :no_content
      expect(person.reload.face).to have_attributes(avatar_checksum: checksum, descriptor:)
    end

    it 'remembers a photo without a face' do
      checksum = attach_avatar(person)

      put "/api/people/#{person.uuid}/face", params: { face: { avatar_checksum: checksum, descriptor: nil } }, as: :json

      expect(person.reload.face).to have_attributes(avatar_checksum: checksum, descriptor: nil)
    end

    it 'replaces the fingerprint of an earlier photo' do
      person.create_face!(avatar_checksum: 'old-photo', descriptor:)
      checksum = attach_avatar(person)

      put "/api/people/#{person.uuid}/face", params: { face: { avatar_checksum: checksum, descriptor: nil } }, as: :json

      expect(Person::Face.sole).to have_attributes(avatar_checksum: checksum, descriptor: nil)
    end

    it 'rejects a fingerprint for a photo that is no longer the avatar' do
      attach_avatar(person)

      put "/api/people/#{person.uuid}/face", params: { face: { avatar_checksum: 'old-photo', descriptor: } }, as: :json

      expect(response).to have_http_status :conflict
      expect(person.reload.face).to be_nil
    end

    it 'rejects a malformed fingerprint' do
      checksum = attach_avatar(person)

      params = { face: { avatar_checksum: checksum, descriptor: [1, 2] } }

      put "/api/people/#{person.uuid}/face", params:, as: :json

      expect(response).to have_http_status :unprocessable_entity
    end
  end

  it 'requires an admin' do
    get '/api/faces'

    expect(response).to have_http_status :unauthorized
  end
end
