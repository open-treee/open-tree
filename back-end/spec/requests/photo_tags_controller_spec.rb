# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Photo tags' do
  let(:owner) { FactoryBot.create(:person, first_name: 'Иван') }
  let(:guest) { FactoryBot.create(:person, first_name: 'Мария') }
  let(:photo) { FactoryBot.create(:photo, album: FactoryBot.create(:album, person: owner)) }
  let(:frame) { { x: 0.25, y: 0.1, width: 0.2, height: 0.3 } }

  def json = response.parsed_body

  def mark(person, **changes)
    post api_photo_tags_path(photo), params: { tag: { person_id: person.uuid, **frame, **changes } }
  end

  it 'asks to sign in first' do
    expect { mark(guest) }.not_to change(PhotoTag, :count)
    expect(response).to have_http_status(:unauthorized)
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'marks a person and shows the photo among those they appear in' do
      mark(guest)
      expect(response).to have_http_status(:created)
      expect(json).to include('x' => 0.25, 'height' => 0.3, 'person' => hash_including('id' => guest.uuid))

      get "/api/people/#{owner.uuid}/albums"
      expect(json.dig(0, 'photos', 0, 'tags').pluck('id')).to eq(photo.tag_ids)

      get "/api/people/#{guest.uuid}/tagged_photos"
      expect(json).to match([hash_including('id' => photo.id, 'owner' => hash_including('id' => owner.uuid))])
    end

    it 'does not repeat the person\'s own photos among those they appear in' do
      mark(owner)

      get "/api/people/#{owner.uuid}/tagged_photos"

      expect(json).to be_empty
    end

    it 'refuses the same person twice, a frame outside the photo and an unknown person' do
      mark(guest)

      mark(guest)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(json['error']).to eq('Person is already marked on this photo.')

      mark(owner, x: 1.5)
      expect(response).to have_http_status(:unprocessable_entity)

      post api_photo_tags_path(photo), params: { tag: { person_id: SecureRandom.uuid, **frame } }
      expect(response).to have_http_status(:not_found)
      expect(photo.tags.count).to eq(1)
    end

    it 'marks someone by name alone, without a person in the tree' do
      post api_photo_tags_path(photo), params: { tag: { name: '  Лилия   Ландышева ', **frame } }

      expect(response).to have_http_status(:created)
      expect(json).to include('name' => 'Лилия Ландышева', 'person' => nil)

      get "/api/people/#{owner.uuid}/albums"
      expect(json.dig(0, 'photos', 0, 'tags')).to match([hash_including('name' => 'Лилия Ландышева', 'person' => nil)])
    end

    it 'refuses a mark without a name and one with both a name and a person' do
      post api_photo_tags_path(photo), params: { tag: { name: ' ', **frame } }
      expect(response).to have_http_status(:unprocessable_entity)

      mark(guest, name: 'Лилия Ландышева')
      expect(response).to have_http_status(:unprocessable_entity)
      expect(photo.tags).to be_empty
    end

    it 'renames a mark and links it to a person' do
      tag = photo.tags.create!(name: 'Лиля Ландышева', **frame)

      patch api_photo_tag_path(photo, tag), params: { tag: { name: ' Лилия  Иванова ' } }
      expect(response).to have_http_status(:ok)
      expect(json).to include('name' => 'Лилия Иванова', 'person' => nil, 'x' => 0.25)

      patch api_photo_tag_path(photo, tag), params: { tag: { name: ' ' } }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(tag.reload.name).to eq('Лилия Иванова')

      patch api_photo_tag_path(photo, tag), params: { tag: { person_id: guest.uuid } }
      expect(json).to include('name' => guest.display_name, 'person' => hash_including('id' => guest.uuid))
      expect(tag.reload).to have_attributes(person: guest, name: nil)
    end

    it 'removes a mark' do
      tag = photo.tags.create!(person: guest, **frame)

      delete api_photo_tag_path(photo, tag)

      expect(response).to have_http_status(:no_content)
      expect(photo.tags.reload).to be_empty
    end

    it 'hides the mark of a deleted person' do
      photo.tags.create!(person: guest, **frame)
      guest.update!(deleted_at: Time.current)

      get "/api/people/#{owner.uuid}/albums"

      expect(json.dig(0, 'photos', 0, 'tags')).to be_empty
    end
  end
end
