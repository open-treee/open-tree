# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Photo likes' do
  let(:photo) { FactoryBot.create(:photo, person: FactoryBot.create(:person)) }

  def json = response.parsed_body

  it 'asks to sign in first' do
    get api_photo_likes_path(photo)
    expect(response).to have_http_status(:unauthorized)
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'saves a like from another network, tells who in the tree it is, and counts it' do
      person = FactoryBot.create(:person, first_name: 'Мария', last_name: 'Громова',
                                          instagram_urls: ['https://www.instagram.com/maria.gromova/'])
      author = { first_name: 'Maria', last_name: 'Gromova', profile_url: 'https://instagram.com/maria.gromova?igsh=1' }

      post api_photo_likes_path(photo), params: { photo_like: { network: 'instagram', reaction: 'love', author: } }

      expect(response).to have_http_status(:created)
      expect(json).to include('network' => 'instagram', 'reaction' => 'love')
      expect(json['author']).to include('name' => 'Maria Gromova', 'network' => 'instagram',
                                        'person' => { 'id' => person.uuid, 'name' => 'Мария Громова' })
      get api_photo_likes_path(photo)
      expect(json.pluck('reaction')).to eq(['love'])
      expect(photo.reload.likes_count).to eq(1)
    end

    it 'saves one like of a person per network' do
      person = FactoryBot.create(:person)
      like = { person_id: person.uuid, network: 'facebook' }

      post api_photo_likes_path(photo), params: { photo_like: like }
      expect { post api_photo_likes_path(photo), params: { photo_like: like } }.not_to change(PhotoLike, :count)
      expect(response).to have_http_status(:unprocessable_entity)

      post api_photo_likes_path(photo), params: { photo_like: like.merge(network: 'odnoklassniki') }
      expect(response).to have_http_status(:created)
    end

    it 'rejects an unknown network, reaction or profile link' do
      author = { first_name: 'Maria', last_name: 'Gromova' }
      [{ network: 'myspace', author: }, { network: 'facebook', reaction: 'poke', author: },
       { network: 'facebook', author: author.merge(profile_url: 'https://example.com/maria') }].each do |photo_like|
        post api_photo_likes_path(photo), params: { photo_like: }
        expect(response).to have_http_status(:unprocessable_entity)
      end
      expect(Author.count).to eq(0)
    end

    it 'removes a like' do
      like = photo.likes.create!(author: FactoryBot.create(:author), network: 'facebook')

      delete api_photo_like_path(photo, like)

      expect(response).to have_http_status(:no_content)
      expect(photo.reload.likes_count).to eq(0)
    end

    it 'adds the account that liked the photo to the tree with its Instagram link' do
      author = FactoryBot.create(:author, profile_key: 'https://www.instagram.com/maria.gromova/')

      post "/api/authors/#{author.id}/person", params: { person: { first_name: 'Мария', gender: 'female' } }

      expect(response).to have_http_status(:created)
      expect(Person.sole.instagram_urls).to eq(['https://www.instagram.com/maria.gromova/'])
    end
  end
end
