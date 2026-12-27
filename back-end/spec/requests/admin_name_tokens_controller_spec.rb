# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ActiveAdmin name tokens' do
  include Devise::Test::IntegrationHelpers

  let(:olexandr) { FactoryBot.create(:person, first_name: 'Олександр', last_name: 'Журавель', gender: 'male') }

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  it 'adds a word the person is also found by and goes back to the person' do
    post name_tokens_path, params: { person_name_token: { person_id: olexandr.id, key: ' Саша ' } }

    expect(response).to redirect_to(person_path(olexandr))
    expect(olexandr.name_tokens.manual.pluck(:key)).to eq(['саша'])
    expect(Person.name_search('Саша Журавель')).to contain_exactly(olexandr)
  end

  it 'adds a shared word to everyone with the same first name' do
    namesake = FactoryBot.create(:person, first_name: 'Олександр', last_name: 'Громов')
    relative = FactoryBot.create(:person, first_name: 'Анастасия', last_name: 'Журавель')
    params = { person_name_token: { person_id: olexandr.id, key: 'Саша', shared: '1', shared_field: 'first_name' } }

    post name_tokens_path, params: params
    follow_redirect!

    expect(response.body).to include('this person and 1 more')
    expect(namesake.name_tokens.manual.pluck(:key)).to eq(['саша'])
    expect(relative.name_tokens.manual).to be_empty
  end

  it 'adds a word that is not shared to this person only' do
    namesake = FactoryBot.create(:person, first_name: 'Олександр', last_name: 'Громов')
    params = { person_name_token: { person_id: olexandr.id, key: 'Саша', shared: '0', shared_field: 'first_name' } }

    post name_tokens_path, params: params

    expect(namesake.name_tokens.manual).to be_empty
  end

  it 'opens the form for the person from the person page' do
    get new_name_token_path(person_name_token: { person_id: olexandr.id })

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Олександр Журавель')
  end

  it 'adds multiple words from one submission' do
    post name_tokens_path, params: { person_name_token: { person_id: olexandr.id, key: 'Саша Шура' } }

    expect(response).to redirect_to(person_path(olexandr))
    expect(olexandr.name_tokens.manual.pluck(:key)).to contain_exactly('саша', 'шура')
  end

  it 'refuses the same word twice for one person' do
    olexandr.name_tokens.manual.create!(key: 'Саша')

    post name_tokens_path, params: { person_name_token: { person_id: olexandr.id, key: 'саша' } }

    expect(response.body).to include('has already been taken')
    expect(olexandr.name_tokens.manual.count).to eq(1)
  end

  it 'lists the words on the person page with a delete link for added ones' do
    token = olexandr.name_tokens.manual.create!(key: 'Саша')

    get person_path(olexandr)

    expect(response.body).to include('саша', 'журавель', name_token_path(token))
  end

  it 'deletes an added word and goes back to the person' do
    token = olexandr.name_tokens.manual.create!(key: 'Саша')

    delete name_token_path(token)

    expect(response).to redirect_to(person_path(olexandr))
    expect(olexandr.name_tokens.manual).to be_empty
  end

  it 'keeps the words that come from the name fields' do
    token = olexandr.name_tokens.find_by!(field: 'first_name')

    delete name_token_path(token)

    expect(response).to have_http_status(:not_found)
    expect(olexandr.name_tokens.where(field: 'first_name')).to exist
  end
end
