# frozen_string_literal: true

require 'rails_helper'

# The Person API covers the main scenario of docs/epics/multiple-spouses.md and its mirror.
RSpec.describe 'People API' do
  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  def json
    response.parsed_body
  end

  def create_person(**attributes)
    post '/api/people', params: { person: attributes }
    expect(response).to have_http_status(:ok)
    json.fetch('id')
  end

  def marry(person_id, **params)
    post "/api/people/#{person_id}/couples", params: params
    expect(response).to have_http_status(:ok)
    json.fetch('id')
  end

  it 'gives one man three wives and keeps each child under its own couple' do
    ivan = create_person(first_name: 'Ivan', gender: 'male')
    anna, maria, elena = %w[Anna Maria Elena].map { |name| create_person(first_name: name, gender: 'female') }
    [anna, maria, elena].each { |wife| marry(ivan, partner_id: wife) }
    create_person(first_name: 'Petr', father_id: ivan, mother_id: anna)
    create_person(first_name: 'Olga', father_id: ivan, mother_id: maria)
    other = create_person(first_name: 'Other', gender: 'male')
    marry(anna, partner_id: other)
    create_person(first_name: 'Half', father_id: other, mother_id: anna)

    get "/api/people/#{ivan}/tree"

    couples = json.fetch('couples')
    expect(couples.map { |couple| couple.dig('partner', 'first_name') }).to eq(%w[Anna Maria Elena])
    expect(couples.map { |couple| couple['children'].map { |child| child.dig('person', 'first_name') } })
      .to eq([%w[Petr], %w[Olga], []])
    expect(Person.where(first_name: 'Ivan').count).to eq(1)
  end

  it 'gives one woman three husbands, with a new partner created on the way' do
    anna = create_person(first_name: 'Anna', gender: 'female')
    2.times { |i| marry(anna, partner_id: create_person(first_name: "Husband#{i}", gender: 'male')) }
    couple_id = marry(anna, partner: { first_name: 'Third', gender: 'male' })

    expect(Couple.find_by!(uuid: couple_id)).to have_attributes(woman: Person.find_by!(uuid: anna))
    get "/api/people/#{anna}/tree"
    expect(json['couples'].map { |couple| couple.dig('partner', 'first_name') }).to eq(%w[Husband0 Husband1 Third])
  end

  it 'shows edits of a person in every couple, and orders couples per partner' do
    ivan = create_person(first_name: 'Ivan', gender: 'male')
    anna = create_person(first_name: 'Anna', gender: 'female')
    maria = create_person(first_name: 'Maria', gender: 'female')
    marry(ivan, partner_id: anna)
    with_maria = marry(ivan, partner_id: maria)

    patch "/api/people/#{ivan}/couples/#{with_maria}", params: { couple: { position: 1, start_date: '1990' } }
    patch "/api/people/#{ivan}", params: { person: { first_name: 'Ivan II' } }

    get "/api/people/#{ivan}/tree"
    expect(json['couples'].map { |couple| couple.dig('partner', 'first_name') }).to eq(%w[Maria Anna])
    get "/api/people/#{anna}/tree"
    expect(json.dig('couples', 0, 'partner', 'first_name')).to eq('Ivan II')
  end

  it 'lists everyone by last name, flagging deleted people so they can be restored' do
    zed = create_person(first_name: 'Zed', last_name: 'B')
    create_person(first_name: 'Amy', last_name: 'A')
    delete "/api/people/#{zed}"

    get '/api/people'
    expect(json.map { |person| person.values_at('first_name', 'deleted') }).to eq([['Amy', false], ['Zed', true]])
  end

  it 'searches all generations of the chosen person before limiting matches' do
    ancestor = FactoryBot.create(:person, first_name: 'Анна', gender: 'female')
    partner = FactoryBot.create(:person, first_name: 'Анн', gender: 'male')
    daughter = FactoryBot.create(:person, first_name: 'Анна', mother: ancestor, father: partner)
    son = FactoryBot.create(:person, first_name: 'Анн', mother: ancestor, deleted_at: Time.current)
    grandchild = FactoryBot.create(:person, first_name: 'Анна', father: son)
    FactoryBot.create(:person, first_name: 'Анн', father: partner)
    FactoryBot.create(:person, first_name: 'Мария', mother: ancestor)
    FactoryBot.create_list(:person, Api::PeopleController::SEARCH_LIMIT, first_name: 'Анн')

    get "/api/people/#{ancestor.uuid}/descendants", params: { q: 'АНН' }

    expect(response).to have_http_status(:ok)
    expect(json.pluck('id')).to contain_exactly(daughter.uuid, grandchild.uuid)
  end

  it 'returns no matches for a person without descendants' do
    leaf = FactoryBot.create(:person, first_name: 'Anna')
    FactoryBot.create(:person, first_name: 'Anna')

    get "/api/people/#{leaf.uuid}/descendants", params: { q: 'Anna' }

    expect(json).to be_empty
  end

  it 'finds a descendant by UUID regardless of case and surrounding spaces' do
    ancestor = FactoryBot.create(:person)
    child = FactoryBot.create(:person, father: ancestor)

    get "/api/people/#{ancestor.uuid}/descendants", params: { q: " #{child.uuid.upcase} " }

    expect(json.pluck('id')).to eq([child.uuid])
  end

  it 'does not find a UUID from outside the chosen branch' do
    ancestor = FactoryBot.create(:person)
    FactoryBot.create(:person, father: ancestor)
    outside = FactoryBot.create(:person)

    get "/api/people/#{ancestor.uuid}/descendants", params: { q: outside.uuid }

    expect(json).to be_empty
  end

  it 'clears a gender sent blank' do
    ivan = create_person(first_name: 'Ivan', gender: 'male')

    patch "/api/people/#{ivan}", params: { person: { gender: '' } }
    expect(json).to include('gender' => nil)
  end

  it 'adds the second parent later without creating another child' do
    anna = create_person(first_name: 'Anna', gender: 'female')
    child = create_person(first_name: 'Child', mother_id: anna)
    ivan = create_person(first_name: 'Ivan', gender: 'male')

    get "/api/people/#{anna}/tree"
    expect(json.dig('children', 0, 'person', 'id')).to eq(child)

    expect { patch "/api/people/#{child}", params: { person: { father_id: ivan } } }.not_to change(Person, :count)
    expect(json).to include('father_id' => ivan, 'mother_id' => anna)
  end

  it 'stores a photo on the person' do
    ivan = create_person(first_name: 'Ivan')
    avatar = fixture_file_upload(Rails.root.join('spec/fixtures/avatar.jpg'), 'image/jpeg')
    patch "/api/people/#{ivan}", params: { person: { avatar: } }

    expect(json['avatar_url']).to eq(rails_blob_url(Person.find_by!(uuid: ivan).avatar, host: request.base_url))
  end

  it 'soft deletes and restores a person with all links kept' do
    ivan = create_person(first_name: 'Ivan')
    child = create_person(first_name: 'Child', father_id: ivan)

    delete "/api/people/#{ivan}"
    expect(response).to have_http_status(:no_content)
    get "/api/people/#{child}"
    expect(json['father_id']).to eq(ivan)

    post "/api/people/#{ivan}/restore"
    expect(json['deleted']).to be(false)
  end

  it 'rejects unknown ids, cycles and duplicate couples without saving anything' do
    ivan = create_person(first_name: 'Ivan')
    son = create_person(first_name: 'Son', father_id: ivan)
    anna = create_person(first_name: 'Anna', gender: 'female')
    marry(ivan, partner_id: anna)

    patch "/api/people/#{ivan}", params: { person: { father_id: son } }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(json['error']).to eq('A person cannot be their own ancestor.')

    expect { post '/api/people', params: { person: { first_name: 'X', mother_id: SecureRandom.uuid } } }
      .not_to change(Person, :count)
    expect(response).to have_http_status(:not_found)

    expect { post "/api/people/#{ivan}/couples", params: { partner_id: anna } }.not_to change(Couple, :count)
    expect(response).to have_http_status(:unprocessable_entity)

    expect { post "/api/people/#{ivan}/couples", params: { partner: { first_name: 'Ghost', gender: 'robot' } } }
      .not_to change(Couple, :count)
    expect(json['error']).to eq('Gender is not included in the list')
  end

  it 'creates a person under the id an offline client chose, once' do
    id = SecureRandom.uuid

    2.times { post '/api/people', params: { person: { id: id.upcase, first_name: 'Offline' } } }

    expect(json).to include('id' => id, 'first_name' => 'Offline')
    expect(Person.where(uuid: id).count).to eq(1)
  end

  it 'ignores an id that is not a uuid' do
    post '/api/people', params: { person: { id: 'not-a-uuid', first_name: 'Server' } }

    expect(json['id']).not_to eq('not-a-uuid')
    expect(Person.find_by!(uuid: json['id']).first_name).to eq('Server')
  end
end
