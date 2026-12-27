# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Chrome extension' do
  let(:headers) do
    admin_user = FactoryBot.create(:admin_user)
    token = ChromeExtension::Session.create(email: admin_user.email, password: admin_user.password).token
    { 'Authorization' => "Bearer #{token}" }
  end

  def add_person(**person)
    avatar = Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/avatar.jpg'), 'image/jpeg')
    post '/api/chrome_extension/people', params: { person: { avatar:, gender: 'unknown', **person } }, headers:
  end

  describe 'adding a person from Instagram' do
    before do
      FactoryBot.create(:person, first_name: 'Дима', last_name: 'Жилов')
      FactoryBot.create(:person, first_name: 'Иван', last_name: 'Горошков')
      allow(Instagram::Profile).to receive(:load).and_raise(Instagram::Profile::Error, 'offline')
    end

    it 'saves the city the Instagram profile shows' do
      profile = instance_double(Instagram::Profile, city: 'Одеса', bio: '')
      allow(Instagram::Profile).to receive(:load).with('https://www.instagram.com/dimagoroshkov_10/').and_return(profile)

      add_person(username: 'dimagoroshkov_10', first_name: 'Дима', last_name: 'Горошков')

      expect(Person.last).to have_attributes(first_name: 'Дима', city: 'Одеса')
    end

    it 'adds the person without a city when Instagram cannot be read' do
      add_person(username: 'dimagoroshkov_10', first_name: 'Дима', last_name: 'Горошков')

      expect(response).to have_http_status(:created)
      expect(Person.last.city).to be_nil
    end

    it 'names a profile without a name after its username' do
      add_person(username: 'dimagoroshkov_10', first_name: '', last_name: '')

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to eq('name' => 'Дима Горошков', 'uuid' => Person.last.uuid,
                                         'first_name' => 'Дима', 'last_name' => 'Горошков')
      expect(Person.last).to have_attributes(first_name: 'Дима', last_name: 'Горошков',
                                             instagram_urls: ['https://www.instagram.com/dimagoroshkov_10/'])
    end

    it 'asks for a name when the username has no known name' do
      add_person(username: 'okna_dveri', first_name: '', last_name: '')

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body).to include('code' => 'name_required')
      expect(Person.with_instagram).to be_empty
    end

    it 'keeps the name the profile shows' do
      add_person(username: 'dimagoroshkov_10', first_name: 'Dmitry', last_name: '')

      expect(Person.last).to have_attributes(first_name: 'Dmitry', last_name: '')
    end

    it 'keeps a typed last name without a first name' do
      add_person(username: 'okna_dveri', first_name: '', last_name: 'Окна')

      expect(Person.last).to have_attributes(first_name: 'Unknown', last_name: 'Окна')
    end

    it 'guesses the gender when the name and the surname agree' do
      FactoryBot.create_list(:person, 2, first_name: 'Анна', gender: 'female')

      add_person(username: 'anna_petrova', first_name: 'Анна', last_name: 'Петрова', gender: '')

      expect(response).to have_http_status(:created)
      expect(Person.last.gender).to eq 'female'
    end

    it 'asks for the gender when the hints disagree and adds nobody' do
      FactoryBot.create_list(:person, 2, first_name: 'Ksenia', gender: 'female')

      add_person(username: 'kseniayeremov', first_name: 'Ksenia', last_name: 'Еремов', gender: '')

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body).to include('code' => 'gender_required',
                                              'signals' => { 'first_name' => 'female', 'last_name' => 'male' })
      expect(Person.with_instagram).to be_empty
    end

    it 'counts a confident photo as a hint' do
      add_person(username: 'ivanov_x', first_name: '', last_name: 'Иванов', gender: '', photo_gender: 'male',
                 photo_gender_probability: '0.93')

      expect(Person.last).to have_attributes(last_name: 'Иванов', gender: 'male')
    end

    it 'keeps the gender chosen in the popup' do
      add_person(username: 'kseniayeremov', first_name: 'Ksenia', last_name: 'Еремов', gender: 'female')

      expect(Person.last.gender).to eq 'female'
    end

    it 'adds nobody when the file is not a photo' do
      avatar = Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/family.ged'), 'image/jpeg')
      person = { avatar:, username: 'dimagoroshkov_10', gender: 'unknown' }
      post('/api/chrome_extension/people', params: { person: }, headers:)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq 'The profile photo must be JPEG, PNG or WebP.'
      expect(Person.with_instagram).to be_empty
    end
  end

  describe 'looking up profiles' do
    it 'returns the name and id of the person who has the profile' do
      anna = FactoryBot.create(:person, first_name: 'Анна', last_name: 'Петрова',
                                        instagram_urls: ['https://www.instagram.com/anna/'])

      post '/api/chrome_extension/lookup', params: { usernames: %w[anna nobody] }, headers:, as: :json

      expect(response.parsed_body['people']).to eq(
        'anna' => { 'name' => 'Анна Петрова', 'uuid' => anna.uuid, 'first_name' => 'Анна', 'last_name' => 'Петрова' },
        'nobody' => nil
      )
    end

    it 'finds the person by an old page as well as the new one' do
      anna = FactoryBot.create(:person, first_name: 'Анна',
                                        instagram_urls: %w[https://www.instagram.com/anna_old/ https://www.instagram.com/anna/])

      post '/api/chrome_extension/lookup', params: { usernames: %w[anna_old anna] }, headers:, as: :json

      expect(response.parsed_body['people'].values.pluck('uuid')).to eq [anna.uuid, anna.uuid]
    end
  end

  it 'links a profile to a person and returns them' do
    anna = FactoryBot.create(:person, first_name: 'Анна')

    patch("/api/chrome_extension/people/#{anna.uuid}/instagram", params: { person: { username: 'anna' } }, headers:)

    expect(response.parsed_body).to include('name' => 'Анна', 'uuid' => anna.uuid, 'first_name' => 'Анна')
    expect(anna.reload.instagram_urls).to eq ['https://www.instagram.com/anna/']
  end

  it 'adds a new page next to the old one' do
    anna = FactoryBot.create(:person, first_name: 'Анна', instagram_urls: ['https://www.instagram.com/anna_old/'])

    patch("/api/chrome_extension/people/#{anna.uuid}/instagram", params: { person: { username: 'anna' } }, headers:)

    expect(anna.reload.instagram_urls).to eq %w[https://www.instagram.com/anna_old/ https://www.instagram.com/anna/]
  end

  it 'refuses a page that belongs to someone else' do
    FactoryBot.create(:person, first_name: 'Ольга', instagram_urls: ['https://www.instagram.com/anna/'])
    anna = FactoryBot.create(:person, first_name: 'Анна')

    patch("/api/chrome_extension/people/#{anna.uuid}/instagram", params: { person: { username: 'anna' } }, headers:)

    expect(response).to have_http_status(:conflict)
    expect(anna.reload.instagram_urls).to be_empty
  end

  it 'renames a person and keeps them findable by the new name' do
    anna = FactoryBot.create(:person, first_name: 'Unknown', last_name: '')

    patch("/api/chrome_extension/people/#{anna.uuid}", params: { person: { first_name: 'Анна', last_name: 'Петрова' } },
                                                       headers:)

    expect(response.parsed_body).to eq('name' => 'Анна Петрова', 'uuid' => anna.uuid, 'first_name' => 'Анна',
                                       'last_name' => 'Петрова')
    expect(Person.name_search('Анна Петрова')).to contain_exactly(anna)
  end

  describe 'deleting a person completely' do
    let(:anna) { FactoryBot.create(:person, first_name: 'Анна', gender: 'female') }

    it 'removes the person and the couple left empty, and keeps the partner' do
      ivan = FactoryBot.create(:person, first_name: 'Иван', gender: 'male')
      own_couple = Couple.create!(woman: anna)
      family = Couple.create!(man: ivan, woman: anna)

      delete("/api/chrome_extension/people/#{anna.uuid}", headers:)

      expect(response).to have_http_status(:no_content)
      expect(Person.exists?(anna.id)).to be false
      expect(Couple.exists?(own_couple.id)).to be false
      expect(family.reload).to have_attributes(man: ivan, woman: nil)
    end

    it 'requires the extension to be signed in' do
      delete "/api/chrome_extension/people/#{anna.uuid}"

      expect(response).to have_http_status(:unauthorized)
      expect(Person.exists?(anna.id)).to be true
    end
  end

  describe 'replacing the photo of a person' do
    let(:anna) { FactoryBot.create(:person, first_name: 'Анна', instagram_urls: ['https://www.instagram.com/Anna.P/']) }

    def replace_avatar(file)
      avatar = Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures', file), 'image/jpeg')
      put "/api/chrome_extension/people/#{anna.uuid}/avatar", params: { person: { avatar: } }, headers:
    end

    it 'saves the picture as the avatar named after the Instagram profile' do
      replace_avatar('avatar.jpg')

      expect(response.parsed_body).to include('name' => 'Анна', 'uuid' => anna.uuid)
      expect(anna.reload.avatar.filename.to_s).to eq 'instagram-anna.p.png'
    end

    it 'keeps the old avatar when the file is not a photo' do
      anna.avatar.attach(io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'old.jpg')

      replace_avatar('family.ged')

      expect(response).to have_http_status(:unprocessable_entity)
      expect(anna.reload.avatar.filename.to_s).to eq 'old.jpg'
    end

    it 'requires the extension to be signed in' do
      put "/api/chrome_extension/people/#{anna.uuid}/avatar"

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
