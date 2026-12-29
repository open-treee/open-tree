# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Facebook extension' do
  let(:headers) do
    admin_user = FactoryBot.create(:admin_user)
    token = ChromeExtension::Session.create(email: admin_user.email, password: admin_user.password).token
    { 'Authorization' => "Bearer #{token}" }
  end
  let(:vana) do
    FactoryBot.create(:person, first_name: 'Ваня', last_name: 'Иванов',
                               facebook_urls: ['https://www.facebook.com/kolya.petrov.10203'])
  end

  def add_person(url, name)
    post('/api/facebook_extension/people', params: { person: { url:, name: } }, headers:, as: :json)
  end

  def link_profile(person, url)
    patch("/api/facebook_extension/people/#{person.uuid}", params: { person: { url: } }, headers:, as: :json)
  end

  it 'finds the person of each profile link and nobody for the others' do
    vana
    urls = ['https://www.facebook.com/Kolya.Petrov.10203?__cft__[0]=AZW', 'https://www.facebook.com/someone.else']

    post('/api/facebook_extension/lookup', params: { urls: }, headers:, as: :json)

    expect(response.parsed_body['people']).to eq(
      urls.first => { 'name' => 'Ваня Иванов', 'uuid' => vana.uuid, 'first_name' => 'Ваня', 'last_name' => 'Иванов' },
      urls.last => nil
    )
  end

  it 'knows a profile linked by name and id from its id' do
    james = FactoryBot.create(:person, first_name: 'James',
                                       facebook_urls: ['https://www.facebook.com/people/James-Smithson/pfbid02ab/'])
    url = 'https://www.facebook.com/people/James-P/pfbid02ab'

    post('/api/facebook_extension/lookup', params: { urls: [url] }, headers:, as: :json)

    expect(response.parsed_body.dig('people', url, 'uuid')).to eq james.uuid
  end

  describe 'adding a person' do
    it 'adds the person with a first and a last name, the profile link and a couple of their own' do
      add_person('https://www.facebook.com/profile.php?id=100012345678&sk=friends', ' Анна  Мария Петрова ')

      expect(response).to have_http_status(:created)
      expect(Person.last).to have_attributes(first_name: 'Анна', last_name: 'Мария Петрова',
                                             facebook_urls: ['https://www.facebook.com/profile.php?id=100012345678'])
      expect(Person.last.couples).to be_present
    end

    it 'adds nobody for a profile that is already in the tree' do
      vana

      expect { add_person('https://www.facebook.com/kolya.petrov.10203', 'Kolya Petrov') }.not_to change(Person, :count)
      expect(response).to have_http_status(:conflict)
      expect(response.parsed_body['error']).to eq 'This Facebook profile is already in the tree: Ваня Иванов.'
    end

    it 'refuses a link that is not a Facebook profile' do
      add_person('https://example.com/anna.petrova', 'Анна')

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq 'This is not a Facebook profile link.'
    end
  end

  describe 'linking a profile to a person in the tree' do
    let(:anna) { FactoryBot.create(:person, first_name: 'Анна', facebook_urls: ['https://www.facebook.com/anna.old.page']) }

    it 'adds the profile to the links the person already has' do
      link_profile(anna, 'https://www.facebook.com/anna.new.page?ref=bookmarks')

      expect(response.parsed_body).to include('name' => 'Анна', 'uuid' => anna.uuid)
      expect(anna.reload.facebook_urls).to eq %w[https://www.facebook.com/anna.old.page https://www.facebook.com/anna.new.page]
    end

    it 'keeps a profile the person already has once' do
      link_profile(anna, 'https://www.facebook.com/Anna.Old.Page')

      expect(response).to have_http_status(:ok)
      expect(anna.reload.facebook_urls).to eq ['https://www.facebook.com/anna.old.page']
    end

    it 'refuses a profile that belongs to someone else' do
      link_profile(anna, vana.facebook_urls.first)

      expect(response).to have_http_status(:conflict)
      expect(anna.reload.facebook_urls).to eq ['https://www.facebook.com/anna.old.page']
    end
  end

  describe 'copying the profile of a person' do
    let(:photo_url) { 'https://scontent.example.fbcdn.net/v/anna.jpg' }
    let(:url) { 'https://www.facebook.com/anna.petrova' }

    def copy_profile(person, details)
      patch("/api/facebook_extension/people/#{person.uuid}",
            params: { person: { url:, **details } }, headers:, as: :json)
    end

    before do
      allow(Facebook::PhotoDownload).to receive(:call).with(photo_url) do
        Rails.root.join('spec/fixtures/avatar.jpg').open
      end
    end

    it 'saves the birth date, the city, the gender and the profile photo' do
      anna = FactoryBot.create(:person, facebook_urls: [url], gender: nil)

      copy_profile(anna, birth_date: '12 марта 1975 г.', city: ' Солнечное ', gender: 'female', photo_url:)

      expect(response).to have_http_status(:ok)
      expect(anna.reload).to have_attributes(birth_date: '1975-03-12', city: 'Солнечное', gender: 'female',
                                             facebook_urls: [url])
      expect(anna.avatar).to be_attached
    end

    it 'keeps what the tree already knows' do
      anna = FactoryBot.create(:person, facebook_urls: [url], birth_date: '1974', city: 'Лесное')

      copy_profile(anna, birth_date: '12 марта 1975 г.', city: 'Солнечное')

      expect(anna.reload).to have_attributes(birth_date: '1974', city: 'Лесное')
    end
  end

  describe 'adding the spouse named in the profile' do
    let(:anna) { FactoryBot.create(:person, first_name: 'Анна', last_name: 'Петрова', gender: nil) }

    def add_spouse(person, url, name)
      post("/api/facebook_extension/people/#{person.uuid}/spouse",
           params: { person: { url:, name: } }, headers:, as: :json)
    end

    it 'adds a new person and pairs them, with the wife told by her surname' do
      add_spouse(anna, 'https://www.facebook.com/boris.petrov', 'Борис Петров')

      expect(response).to have_http_status(:created)
      boris = Person.find_by!(uuid: response.parsed_body['uuid'])
      expect(boris).to have_attributes(first_name: 'Борис', facebook_urls: ['https://www.facebook.com/boris.petrov'])
      expect(anna.couples.sole).to have_attributes(man: boris, woman: anna)
    end

    it 'pairs with the person who is already in the tree, once' do
      vana.update!(gender: 'male')

      add_spouse(anna, vana.facebook_urls.first, 'Kolya Petrov')

      expect(response).to have_http_status(:ok)
      expect(anna.reload.partners).to eq [vana]
      expect { add_spouse(anna, vana.facebook_urls.first, 'Kolya Petrov') }.not_to change(Couple, :count)
    end

    it 'adds nobody when the two cannot be a couple in the tree' do
      vana.update!(gender: 'male')
      oleg = FactoryBot.create(:person, first_name: 'Олег', gender: 'male')

      add_spouse(oleg, vana.facebook_urls.first, 'Kolya Petrov')

      expect(response).to have_http_status(:unprocessable_entity)
      expect(oleg.partners).to be_empty
    end
  end

  it 'requires the extension to be signed in' do
    post '/api/facebook_extension/lookup', params: { urls: [] }, as: :json

    expect(response).to have_http_status(:unauthorized)
  end
end
