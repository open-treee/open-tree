require 'rails_helper'

RSpec.describe 'Photo uploads' do
  let(:image_path) { Rails.root.join('spec/fixtures/avatar.jpg') }
  let(:upload) { fixture_file_upload(image_path, 'image/jpeg') }

  around do |example|
    previous_setting = Api::PhotosController.allow_forgery_protection
    Api::PhotosController.allow_forgery_protection = true
    example.run
  ensure
    Api::PhotosController.allow_forgery_protection = previous_setting
  end

  it 'requires an admin session' do
    expect { post api_photos_path, params: { photo: upload } }.not_to change(Photo, :count)
    expect(response).to have_http_status(:unauthorized)
  end

  context 'when an admin is signed in' do
    let(:csrf_headers) do
      get api_session_path
      { 'X-CSRF-Token' => response.headers['X-CSRF-Token'] }
    end

    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'lists photos without a person and assigns one to a person' do
      person = FactoryBot.create(:person)
      loose_photo = FactoryBot.create(:photo)
      FactoryBot.create(:photo, person:)
      FactoryBot.create(:photo, album: FactoryBot.create(:album))

      get api_photos_path
      expect(response.parsed_body.pluck('id')).to eq([loose_photo.id])

      patch api_photo_path(loose_photo), params: { photo: { person_id: person.uuid } }, headers: csrf_headers
      expect(response).to have_http_status(:ok)
      expect(loose_photo.reload.person).to eq(person)
    end

    it 'creates a photo with the uploaded image' do
      expect { post api_photos_path, params: { photo: upload }, headers: csrf_headers }.to change(Photo, :count)

      expect(response).to have_http_status(:created)
      photo = Photo.find(response.parsed_body.fetch('id'))
      expect(photo.photo.download).to eq(image_path.binread)
    end

    it 'uploads and lists photos for the person identified by their UUID' do
      person = FactoryBot.create(:person)
      unrelated_photo = FactoryBot.create(:photo, person: FactoryBot.create(:person))
      FactoryBot.create(:photo)

      post api_person_photos_path(person.uuid), params: { photo: upload }, headers: csrf_headers

      expect(response).to have_http_status(:created)
      photo_id = response.parsed_body.fetch('id')
      expect(Photo.find(photo_id).person).to eq(person)

      get api_person_photos_path(person.uuid)
      expect(response.parsed_body).to match([hash_including('id' => photo_id, 'image_url' => start_with('/rails/'))])

      get api_person_photos_path(unrelated_photo.person.uuid)
      expect(response.parsed_body.pluck('id')).to eq([unrelated_photo.id])
    end

    it 'keeps one copy of a photo that is uploaded to the same gallery again' do
      person = FactoryBot.create(:person)
      album = FactoryBot.create(:album, person:)
      post api_person_photos_path(person.uuid), params: { photo: upload }, headers: csrf_headers
      photo_id = response.parsed_body.fetch('id')

      expect do
        post api_person_photos_path(person.uuid), params: { photo: upload }, headers: csrf_headers
      end.not_to change { [Photo.count, ActiveStorage::Blob.count] }
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['id']).to eq(photo_id)

      post api_person_album_photos_path(person.uuid, album), params: { photo: upload }, headers: csrf_headers
      expect(response).to have_http_status(:created)
    end

    it 'stores the Facebook image locally and provides an attachment download' do
      person = FactoryBot.create(:person)
      link = 'https://www.facebook.com/photo/?fbid=12345'
      allow(Facebook::PhotoDownload).to receive(:call).with(link).and_return(StringIO.new(image_path.binread))

      post api_person_photos_path(person.uuid), params: { facebook_url: link }, headers: csrf_headers

      expect(response).to have_http_status(:created)
      download_url = response.parsed_body.fetch('download_url')
      get download_url
      follow_redirect!
      expect(response.headers['Content-Disposition']).to start_with('attachment;')
      expect(response.body.b).to eq(image_path.binread)
    end

    it 'leaves the gallery intact if a Facebook link does not contain an image' do
      person = FactoryBot.create(:person)
      url = 'https://www.facebook.com/photo/?fbid=12345'
      allow(Facebook::PhotoDownload).to receive(:call).with(url).and_return(StringIO.new('<html>Sign in</html>'))

      expect do
        post api_person_photos_path(person.uuid), params: { facebook_url: url }, headers: csrf_headers
      end.not_to change { [Photo.count, ActiveStorage::Blob.count] }
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'deletes only a photo owned by that person and removes the associated comments' do
      person = FactoryBot.create(:person)
      other_person = FactoryBot.create(:person)
      post api_person_photos_path(person.uuid), params: { photo: upload }, headers: csrf_headers
      photo = Photo.find(response.parsed_body.fetch('id'))
      post api_photo_comments_path(photo), params: {
        comment: { body: 'A family photo', author: { first_name: 'Ivan', last_name: 'Yordanov' } }
      }, headers: csrf_headers
      comment = photo.comments.sole

      expect do
        delete api_person_photo_path(other_person.uuid, photo), headers: csrf_headers
      end.not_to change(Photo, :count)
      expect(response).to have_http_status(:not_found)

      delete api_person_photo_path(person.uuid, photo), headers: csrf_headers
      expect(response).to have_http_status(:no_content)
      expect(Photo.exists?(photo.id)).to be false
      expect(PhotoComment.exists?(comment.id)).to be false
      expect(Author.exists?(comment.author_id)).to be true
      expect(ActiveStorage::Attachment.where(record: photo)).to be_empty
    end

    it 'deletes any photo by its own address' do
      photo = FactoryBot.create(:photo, person: FactoryBot.create(:person))

      delete api_photo_path(photo), headers: csrf_headers

      expect(response).to have_http_status(:no_content)
      expect(Photo.exists?(photo.id)).to be false
    end

    it 'edits and clears the description of an album photo' do
      album = FactoryBot.create(:album, person: FactoryBot.create(:person))
      photo = FactoryBot.create(:photo, album:)
      path = api_person_album_photo_path(album.person.uuid, album, photo)

      patch path, params: { photo: { description: "  Свадьба в Солнечном, 1975\n" } }, headers: csrf_headers
      expect(response.parsed_body).to include('id' => photo.id, 'description' => 'Свадьба в Солнечном, 1975')

      patch path, params: { photo: { description: '' } }, headers: csrf_headers
      expect(response).to have_http_status(:ok)
      expect(photo.reload.description).to be_nil
    end

    it 'refuses to edit the description of another person photo or to save an overlong one' do
      photo = FactoryBot.create(:photo, person: FactoryBot.create(:person))
      description = 'а' * Photo::DESCRIPTION_MAX_LENGTH.next

      patch api_person_photo_path(FactoryBot.create(:person).uuid, photo),
            params: { photo: { description: 'Не моё фото' } }, headers: csrf_headers
      expect(response).to have_http_status(:not_found)

      patch api_person_photo_path(photo.person.uuid, photo), params: { photo: { description: } }, headers: csrf_headers
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to include('Description')
      expect(photo.reload.description).to be_nil
    end

    it 'rejects an upload without a CSRF token' do
      expect { post api_photos_path, params: { photo: upload } }.not_to change(Photo, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'rejects a file whose contents do not match a supported image' do
      other_file = fixture_file_upload(Rails.root.join('spec/fixtures/family.ged'), 'image/jpeg')
      expect { post api_photos_path, params: { photo: other_file }, headers: csrf_headers }.not_to change(Photo, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'rolls back the records if storage fails' do
      allow(ActiveStorage::Blob.service).to receive(:upload).and_raise(IOError, 'Storage unavailable')
      record_counts = [Photo.count, ActiveStorage::Blob.count]

      expect do
        post api_photos_path, params: { photo: upload }, headers: csrf_headers
      end.to raise_error(IOError, 'Storage unavailable')
      expect([Photo.count, ActiveStorage::Blob.count]).to eq(record_counts)
    end
  end
end
