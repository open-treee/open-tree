# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API Chrome extension relatives' do
  let(:headers) do
    admin_user = FactoryBot.create(:admin_user)
    token = ChromeExtension::Session.create(email: admin_user.email, password: admin_user.password).token
    { 'Authorization' => "Bearer #{token}" }
  end
  let(:anna) { FactoryBot.create(:person, first_name: 'Анна', last_name: 'Петрова', gender: 'female') }
  let(:maria) { FactoryBot.create(:person, first_name: 'Мария', gender: 'female') }
  let(:boris) { FactoryBot.create(:person, first_name: 'Борис', gender: 'male') }

  def assign(relationship, relative_uuid)
    post("/api/chrome_extension/people/#{anna.uuid}/relatives",
         params: { relative: { relationship:, uuid: relative_uuid } }, headers:)
  end

  it 'finds people by name with their birth date, gender, photo, parents and partners' do
    mother = FactoryBot.create(:person, first_name: 'Ольга', last_name: 'Петрова', gender: 'female')
    maria = FactoryBot.create(:person, first_name: 'Мария', last_name: 'Петрова', gender: 'female', birth_date: '1950',
                                       mother:)
    Couple.create!(man: boris, woman: maria)
    maria.avatar.attach(io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'avatar.jpg')

    get('/api/chrome_extension/people', params: { q: 'мария пет' }, headers:)

    expect(response.parsed_body).to contain_exactly(
      include('name' => 'Мария Петрова', 'birth_date' => '1950', 'gender' => 'female', 'father' => nil,
              'mother' => 'Ольга Петрова', 'partners' => ['Борис'], 'avatar_url' => a_string_including('avatar.jpg'))
    )
  end

  it 'finds families by the name of a partner' do
    family = Couple.create!(man: FactoryBot.create(:person, first_name: 'Иван', last_name: 'Петров', gender: 'male'))

    get('/api/chrome_extension/couples', params: { q: 'Иван' }, headers:)

    expect(response.parsed_body).to eq([{ 'uuid' => family.uuid, 'name' => 'Иван Петров Family' }])
  end

  describe 'guessing a name to search for' do
    before { FactoryBot.create(:person, first_name: 'Дима', last_name: 'Горошков') }

    it 'reads a Latin profile name the way the tree spells it' do
      get('/api/chrome_extension/name_guess', params: { username: 'xyz_2020', display_name: 'Dima Goroshkov' }, headers:)

      expect(response.parsed_body).to eq('first_name' => 'Дима', 'last_name' => 'Горошков')
    end

    it 'falls back to the username' do
      get('/api/chrome_extension/name_guess', params: { username: 'dimagoroshkov_10', display_name: '' }, headers:)

      expect(response.parsed_body).to eq('first_name' => 'Дима', 'last_name' => 'Горошков')
    end

    it 'guesses nothing without names the tree knows' do
      get('/api/chrome_extension/name_guess', params: { username: 'okna_dveri', display_name: '' }, headers:)

      expect(response.parsed_body).to eq({})
    end
  end

  describe 'parents' do
    it 'makes a woman the mother' do
      assign('mother', maria.uuid)

      expect(response).to have_http_status(:ok)
      expect(anna.reload.mother).to eq maria
    end

    it 'keeps the mother who is already there' do
      anna.update!(mother: FactoryBot.create(:person, first_name: 'Ольга', gender: 'female'))

      assign('mother', maria.uuid)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq 'Анна Петрова already has a mother: Ольга.'
      expect(anna.reload.mother.first_name).to eq 'Ольга'
    end

    it 'refuses a man as the mother' do
      assign('mother', boris.uuid)

      expect(response.parsed_body['error']).to eq 'Борис cannot be a mother.'
      expect(anna.reload.mother).to be_nil
    end

    it 'takes both parents from a family' do
      family = Couple.create!(man: boris, woman: maria)

      assign('parents', family.uuid)

      expect(anna.reload).to have_attributes(father: boris, mother: maria)
      expect(family.children).to contain_exactly(anna)
    end
  end

  describe 'siblings' do
    it 'gives the sister the parents of the person' do
      anna.update!(mother: maria)
      olga = FactoryBot.create(:person, first_name: 'Ольга', gender: 'female')

      assign('sister', olga.uuid)

      expect(olga.reload.mother).to eq maria
    end

    it 'gives the person the parents of the brother' do
      brother = FactoryBot.create(:person, first_name: 'Глеб', gender: 'male', father: boris)

      assign('brother', brother.uuid)

      expect(anna.reload.father).to eq boris
    end

    it 'needs the parents of one of them' do
      assign('sister', FactoryBot.create(:person, first_name: 'Ольга', gender: 'female').uuid)

      expect(response.parsed_body['error']).to eq 'Add the parents of one of them first.'
    end
  end

  describe 'partners' do
    it 'pairs the person with her husband in her own couple' do
      own_couple = Couple.create!(woman: anna)
      boris_couple = Couple.create!(man: boris)

      assign('husband', boris.uuid)

      expect(own_couple.reload).to have_attributes(man: boris, woman: anna)
      expect(Couple.exists?(boris_couple.id)).to be false
    end

    it 'does not pair a couple twice' do
      Couple.create!(man: boris, woman: anna)

      expect { assign('husband', boris.uuid) }.not_to change(Couple, :count)
      expect(response).to have_http_status(:ok)
    end
  end

  it 'reports a relative who is not in the tree' do
    assign('mother', 'missing')

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body['error']).to eq 'Person not found.'
  end

  it 'requires the extension to be signed in' do
    get '/api/chrome_extension/people', params: { q: 'Анна' }

    expect(response).to have_http_status(:unauthorized)
  end
end
