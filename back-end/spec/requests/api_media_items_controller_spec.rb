# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API media items' do
  include Devise::Test::IntegrationHelpers

  let(:person) { FactoryBot.create(:person) }
  let(:video_path) { Rails.root.join('spec/fixtures/clip.mp4') }

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'lists the media of one person, newest first' do
      text = FactoryBot.create(:media_item, person:)
      audio = FactoryBot.create(:audio_item, person:, title: 'Song')
      FactoryBot.create(:media_item)

      get api_person_media_items_path(person.uuid)

      expect(response.parsed_body).to match [
        hash_including('id' => audio.id, 'kind' => 'audio', 'name' => 'Song', 'file_url' => start_with('/rails/')),
        hash_including('id' => text.id, 'kind' => 'text', 'body' => text.body, 'file_url' => nil)
      ]
    end

    it 'uploads a video that plays from any position' do
      file = fixture_file_upload(video_path, 'video/mp4')
      post api_person_media_items_path(person.uuid), params: { media_item: { kind: 'video', title: 'Wedding', file: } }

      expect(response).to have_http_status :created
      expect(person.media_items.sole).to be_a(MediaItem::Video)

      get response.parsed_body['file_url']
      get response.location, headers: { 'Range' => 'bytes=10-19' }
      expect(response).to have_http_status :partial_content
      expect(response.media_type).to eq 'video/mp4'
      expect(response.body.b).to eq video_path.binread[10..19]
    end

    it 'shows what file a document is and opens it in the browser' do
      FactoryBot.create(:document_item, person:)

      get api_person_media_items_path(person.uuid)
      document = response.parsed_body.sole
      expect(document).to include('kind' => 'document', 'name' => 'birth certificate', 'file_size' => '9 Bytes',
                                  'filename' => 'birth certificate.pdf', 'content_type' => 'application/pdf')

      get document['file_url']
      get response.location
      expect(response.headers['Content-Disposition']).to start_with 'inline'
      expect(response.media_type).to eq 'application/pdf'
    end

    it 'explains what is wrong with a new item' do
      [
        [{ kind: 'photo' }, 'Choose the kind'],
        [{ kind: 'text', body: '' }, "Body can't be blank"],
        [{ kind: 'audio' }, "File can't be blank"],
        [{ kind: 'video', file: 'clip.mp4' }, 'Choose a file']
      ].each do |media_item, message|
        post api_person_media_items_path(person.uuid), params: { media_item: }

        expect(response).to have_http_status :unprocessable_entity
        expect(response.parsed_body['error']).to include message
      end
      expect(MediaItem.count).to eq 0
    end

    it 'changes the words of an item but not its kind' do
      text = FactoryBot.create(:media_item, person:)

      patch api_person_media_item_path(person.uuid, text),
            params: { media_item: { title: 'The house', body: 'It still stands.', kind: 'video' } }

      expect(response.parsed_body).to include('title' => 'The house', 'body' => 'It still stands.', 'kind' => 'text')
    end

    it 'deletes an item of this person only' do
      item = FactoryBot.create(:media_item, person:)
      other = FactoryBot.create(:media_item)

      delete api_person_media_item_path(person.uuid, item)
      expect(response).to have_http_status :no_content

      delete api_person_media_item_path(person.uuid, other)
      expect(response).to have_http_status :not_found
      expect(MediaItem.all).to eq [other]
    end
  end

  it 'requires an admin' do
    get api_person_media_items_path(person.uuid)

    expect(response).to have_http_status :unauthorized
  end
end
