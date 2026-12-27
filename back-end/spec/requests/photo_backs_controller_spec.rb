# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Back side of a photo' do
  let(:photo) { FactoryBot.create(:photo, person: FactoryBot.create(:person)) }
  let(:image_path) { Rails.root.join('spec/fixtures/avatar.jpg') }
  let(:image) { fixture_file_upload(image_path, 'image/jpeg') }

  def upload(file = image) = post(api_photo_back_path(photo), params: { back: file })

  it 'asks to sign in first' do
    upload
    expect(response).to have_http_status(:unauthorized)
    expect(photo.reload.back).not_to be_attached
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'adds, shows and removes the back side' do
      upload
      expect(response).to have_http_status(:created)
      back_url = response.parsed_body.fetch('back_url')
      expect(photo.reload.back.download).to eq(image_path.binread)

      get api_person_photos_path(photo.person.uuid)
      expect(response.parsed_body.sole).to include('id' => photo.id, 'back_url' => back_url)

      delete api_photo_back_path(photo)
      expect(response).to have_http_status(:no_content)
      expect(photo.reload.back).not_to be_attached
    end

    it 'keeps the current back side when the new file is not an image' do
      upload
      upload(fixture_file_upload(Rails.root.join('spec/fixtures/family.ged'), 'image/jpeg'))

      expect(response).to have_http_status(:unprocessable_entity)
      expect(photo.reload.back.download).to eq(image_path.binread)
    end
  end
end
