# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Faces on photos' do
  let(:person) { FactoryBot.create(:person, first_name: 'Лилия') }
  let(:photo) { FactoryBot.create(:photo) }
  let(:frame) { { x: 0.4, y: 0.4, width: 0.2, height: 0.2 } }
  let(:numbers) { Array.new(PhotoFace::DESCRIPTOR_SIZE, 0.1) }

  def json = response.parsed_body

  def signed(identity, **face)
    FactoryBot.create(:photo_face, **face).sign!({ person_id: nil, name: nil, **identity })
  end

  def matches_of(tag)
    get api_photo_tag_matches_path(tag.photo_id, tag)
    json['matches'].map { |match| match.dig('face', 'id') }
  end

  def suggestions_on(photo)
    get api_photo_faces_path(photo)
    json['suggestions'].map { |suggestion| [suggestion.dig('face', 'id'), suggestion.dig('tag', 'name')] }
  end

  it 'asks to sign in first' do
    get api_unread_photos_path
    expect(response).to have_http_status(:unauthorized)
    post api_photo_faces_path(photo), params: { faces: [] }
    expect(response).to have_http_status(:unauthorized)
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    describe 'reading photos' do
      def add_image(photo)
        photo.photo.attach(io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'avatar.jpg')
      end

      it 'offers the photos of albums first and skips the ones already read' do
        loose = FactoryBot.create(:photo)
        in_album = FactoryBot.create(:photo, album: FactoryBot.create(:album))
        read = FactoryBot.create(:photo, faces_read_at: Time.current)
        [loose, in_album, read].each { |photo| add_image(photo) }

        get api_unread_photos_path

        expect(json).to include('total' => 3, 'unread' => 2, 'unread_in_albums' => 1)
        expect(json['photos'].pluck('id')).to eq([in_album.id, loose.id])
      end

      it 'saves the faces once and connects the people already tagged on the photo' do
        tag = photo.tags.create!(name: 'Ландышева Лиля', x: 0.38, y: 0.38, width: 0.25, height: 0.25)
        faces = [{ **frame, x: 0.1, pixels: 60, descriptor: numbers }, { **frame, pixels: 60, descriptor: numbers }]

        2.times { post api_photo_faces_path(photo), params: { faces: }, as: :json }

        expect(response).to have_http_status(:created)
        expect(json).to include('read' => true, 'faces' => [hash_including('x' => 0.1), hash_including('x' => 0.4)])
        expect(tag.reload.face).to eq(photo.faces.last)
      end

      it 'keeps the place of a tiny face without comparing it' do
        post api_photo_faces_path(photo),
             params: { faces: [{ **frame, pixels: PhotoFace::MIN_COMPARABLE_PIXELS.pred, descriptor: numbers }] },
             as: :json

        expect(photo.faces.sole.descriptor).to be_nil
      end

      it 'refuses incomplete face data and leaves the photo unread' do
        post api_photo_faces_path(photo), params: { faces: [{ **frame, pixels: 60, descriptor: [0.1] }] }, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(photo.reload).to have_attributes(faces_read_at: nil, faces: [])
      end

      it 'connects a new tag to the face inside its frame' do
        face = FactoryBot.create(:photo_face, photo:)
        FactoryBot.create(:photo_face, photo:, x: 0.0)

        post api_photo_tags_path(photo), params: { tag: { name: 'Ландышева Лиля', **frame } }

        expect(photo.tags.sole.face).to eq(face)
      end
    end

    describe 'finding a tagged person on other photos' do
      it 'puts the closest faces first and measures them from the closest example' do
        tag = signed({ person_id: person.id }, likeness: 0.0)
        signed({ person_id: person.id }, likeness: 0.6)
        near_second = FactoryBot.create(:photo_face, likeness: 0.5)
        near_first = FactoryBot.create(:photo_face, likeness: 0.2)
        FactoryBot.create(:photo_face, numbers: Array.new(PhotoFace::DESCRIPTOR_SIZE, 0.3))

        expect(matches_of(tag)).to eq([near_second.id, near_first.id])
        expect(json).to include('examples' => 2, 'total' => 2)
        expect(json.dig('matches', 0, 'distance')).to be_within(0.01).of(0.1)
      end

      it 'offers one face of a photo and leaves out signed faces and photos with this person' do
        tag = signed({ name: 'Ландышева Лиля' })
        FactoryBot.create(:photo_face, photo: tag.photo, x: 0.0)
        signed({ person_id: person.id }, likeness: 0.1)
        closest = FactoryBot.create(:photo_face, photo:, likeness: 0.1)
        FactoryBot.create(:photo_face, photo:, likeness: 0.2, x: 0.0)

        expect(matches_of(tag)).to eq([closest.id])
      end

      it 'compares with clear faces when there are some and calls only clear close faces likely' do
        small = PhotoFace::MIN_CLEAR_PIXELS.pred
        tag = signed({ person_id: person.id }, likeness: 0.0)
        signed({ person_id: person.id }, likeness: 1.0, pixels: small)
        FactoryBot.create(:photo_face, likeness: 1.0)
        likely = FactoryBot.create(:photo_face, likeness: 0.1)
        blurry = FactoryBot.create(:photo_face, likeness: 0.2, pixels: small)
        distant = FactoryBot.create(:photo_face, likeness: 0.5)

        expect(matches_of(tag)).to eq([likely.id, blurry.id, distant.id])
        expect(json['matches'].pluck('likely')).to eq([true, false, false])
      end

      it 'signs the confirmed faces and uses them as examples' do
        tag = signed({ person_id: person.id }, likeness: -0.3)
        confirmed = FactoryBot.create(:photo_face, photo:, likeness: 0.1)
        further = FactoryBot.create(:photo_face, likeness: 0.6)

        post api_photo_tag_matches_path(tag.photo_id, tag), params: { face_ids: [confirmed.id] }

        expect(response).to have_http_status(:created)
        expect(json.sole).to include('photo_id' => photo.id, 'person' => hash_including('id' => person.uuid),
                                     **frame.stringify_keys)
        expect(confirmed.reload.tag.person).to eq(person)
        expect(matches_of(tag)).to eq([further.id])
      end

      it 'signs nothing when one of the faces has already been signed' do
        tag = signed({ name: 'Ландышева Лиля' })
        taken = signed({ person_id: person.id }).face
        free = FactoryBot.create(:photo_face)

        post api_photo_tag_matches_path(tag.photo_id, tag), params: { face_ids: [free.id, taken.id] }

        expect(response).to have_http_status(:not_found)
        expect(free.reload.tag).to be_nil
      end

      it 'does not offer a rejected face for this person again' do
        tag = signed({ person_id: person.id })
        other_tag = signed({ name: 'Ремчук Анна' })
        face = FactoryBot.create(:photo_face, photo:)

        2.times { post api_photo_tag_rejections_path(tag.photo_id, tag), params: { face_id: face.id } }

        expect(response).to have_http_status(:created)
        expect(matches_of(tag)).to be_empty
        expect(matches_of(other_tag)).to eq([face.id])
        expect(suggestions_on(photo)).to eq([[face.id, 'Ремчук Анна']])
      end
    end

    describe 'suggestions on an open photo' do
      it 'suggests the closest person for a face, each person once' do
        signed({ name: 'Ландышева Лиля' }, likeness: 0.0)
        signed({ name: 'Ремчук Анна' }, likeness: 0.3)
        face = FactoryBot.create(:photo_face, photo:, likeness: 0.05)
        FactoryBot.create(:photo_face, photo:, likeness: 0.1, x: 0.0)

        expect(suggestions_on(photo)).to eq([[face.id, 'Ландышева Лиля']])
      end

      it 'suggests neither people already on the photo nor deleted ones nor distant faces' do
        signed({ name: 'Ландышева Лиля' }, likeness: 0.0)
        signed({ name: 'Ландышева Лиля' }, photo:, x: 0.0, likeness: 0.0)
        signed({ person_id: FactoryBot.create(:person, deleted_at: Time.current).id }, likeness: 0.0)
        signed({ name: 'Ремчук Анна' }, likeness: PhotoFace::Suggestions::DISTANCE_LIMIT + 0.1)
        FactoryBot.create(:photo_face, photo:, likeness: 0.0)

        expect(suggestions_on(photo)).to be_empty
      end

      it 'suggests people only from clear faces' do
        small = PhotoFace::MIN_CLEAR_PIXELS.pred
        signed({ name: 'Ландышева Лиля' }, pixels: small)
        signed({ name: 'Ремчук Анна' }, likeness: 0.2)
        FactoryBot.create(:photo_face, photo:, pixels: small, x: 0.0)
        face = FactoryBot.create(:photo_face, photo:)

        expect(suggestions_on(photo)).to eq([[face.id, 'Ремчук Анна']])
      end
    end
  end
end
