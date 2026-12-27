# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API comment authors in the tree' do
  let(:author) { FactoryBot.create(:author) }
  let(:path) { "/api/authors/#{author.id}/person" }

  def json = response.parsed_body

  it 'asks to sign in first' do
    expect { post path, params: { person: { first_name: 'Леонид' } } }.not_to change(Person, :count)
    expect(response).to have_http_status(:unauthorized)
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'suggests a Latin name the way the tree spells it, and the gender the name tells' do
      FactoryBot.create(:person, first_name: 'Леонид', last_name: 'Громов', gender: 'male')
      FactoryBot.create(:person, first_name: 'Леонид', gender: 'male')

      get "#{path}/new"

      expect(json).to eq('first_name' => 'Леонид', 'last_name' => 'Громов', 'gender' => 'male',
                         'query' => 'Леонид Громов')
    end

    it 'searches by the last name when nobody in the tree has the full name' do
      FactoryBot.create(:person, first_name: 'Елена', last_name: 'Калмани')
      author.update!(first_name: 'Олена', last_name: 'Калмани')

      get "#{path}/new"

      expect(json).to include('first_name' => 'Олена', 'query' => 'Калмани')
    end

    it 'suggests a Cyrillic name, and one the tree does not know, as Facebook shows it' do
      get "#{path}/new"
      expect(json).to include('first_name' => 'Leonid', 'last_name' => 'Gromov')

      author.update!(first_name: 'Олена', last_name: 'Степанова Лозан')
      get "#{path}/new"
      expect(json).to include('first_name' => 'Олена', 'last_name' => 'Степанова Лозан', 'gender' => nil)
    end

    it 'adds the author to the tree with their profile link, and only once' do
      post path, params: { person: { first_name: ' Леонид ', last_name: 'Громов', gender: 'male' } }

      person = Person.sole
      expect(response).to have_http_status(:created)
      expect(json).to include('id' => author.id, 'person' => { 'id' => person.uuid, 'name' => 'Леонид Громов' })
      expect(person).to have_attributes(gender: 'male', facebook_urls: [author.account.url])
      expect(person.couples).to be_present

      expect { post path, params: { person: { first_name: 'Леонид' } } }.not_to change(Person, :count)
      expect(response).to have_http_status(:conflict)
      expect(json['error']).to eq('This profile is already in the tree: Леонид Громов.')
    end

    it 'gives the new person the picture the author has next to the comment' do
      author.avatar.attach(io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'avatar.jpg')

      post path, params: { person: { first_name: 'Леонид' } }

      expect(Person.sole.avatar.blob).to eq(author.avatar.blob)
    end

    it 'leaves the gender unknown when the admin is not sure' do
      post path, params: { person: { first_name: 'Леонид', gender: 'unknown' } }

      expect(Person.sole.gender).to be_nil
    end

    it 'links the author to a person in the tree and shows them next to the comment' do
      old_page = 'https://www.facebook.com/leonid.old.page'
      person = FactoryBot.create(:person, first_name: 'Леонид', last_name: 'Громов', facebook_urls: [old_page])
      photo = FactoryBot.create(:photo, person: FactoryBot.create(:person))
      photo.comments.create!(author:, body: 'Это мой дед')

      patch path, params: { person: { id: person.uuid } }

      linked = { 'id' => person.uuid, 'name' => 'Леонид Громов' }
      expect(json).to include('profile_url' => author.account.url, 'person' => linked)
      expect(person.reload.facebook_urls).to eq([old_page, author.account.url])

      get api_person_photos_path(photo.person.uuid)
      expect(json.dig(0, 'comments', 0, 'author', 'person')).to eq(linked)

      person.update!(deleted_at: Time.current)
      get api_person_photos_path(photo.person.uuid)
      expect(json.dig(0, 'comments', 0, 'author', 'person')).to be_nil
    end

    it 'refuses an author without a Facebook profile' do
      author.update!(profile_key: nil)

      expect { post path, params: { person: { first_name: 'Леонид' } } }.not_to change(Person, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
