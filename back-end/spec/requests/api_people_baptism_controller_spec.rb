# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Person baptism' do
  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  let(:child) { FactoryBot.create(:person, first_name: 'Mila', gender: 'female') }
  let(:godfather) { FactoryBot.create(:person, first_name: 'Oleg', last_name: 'Morozov', gender: 'male') }
  let(:godmother) { FactoryBot.create(:person, first_name: 'Nina', last_name: 'Morozova', gender: 'female') }

  it 'saves baptism date, place and several godparents' do
    patch "/api/people/#{child.uuid}",
          params: {
            person: {
              baptism_date: '1987-05-15',
              baptism_place: 'Солнечное',
              godparents: [{ person_id: godfather.uuid }, { person_id: godmother.uuid }, { name: 'Aunt Olga' }]
            }
          },
          as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include(
      'baptism_date' => '1987-05-15',
      'baptism_place' => 'Солнечное'
    )
    expect(response.parsed_body['godparents']).to contain_exactly(
      { 'id' => godfather.uuid, 'name' => 'Oleg Morozov', 'deleted' => false },
      { 'id' => godmother.uuid, 'name' => 'Nina Morozova', 'deleted' => false },
      { 'id' => nil, 'name' => 'Aunt Olga', 'deleted' => false }
    )
  end

  it 'creates a person with baptism details' do
    post '/api/people',
         params: {
           person: {
             first_name: 'Mila', gender: 'female', baptism_date: '2010', baptism_place: 'Odesa',
             godparents: [{ name: 'Aunt Olga' }]
           }
         },
         as: :json

    expect(response.parsed_body).to include('baptism_date' => '2010', 'baptism_place' => 'Odesa')
    expect(response.parsed_body['godparents']).to eq([{ 'id' => nil, 'name' => 'Aunt Olga', 'deleted' => false }])
  end

  it 'shows baptism details and godchildren on the person pages' do
    child.update!(baptism_date: '2010', baptism_place: 'Odesa')
    child.replace_godparents!([{ person_id: godfather.uuid }])

    get "/api/people/#{child.uuid}/profile"
    expect(response.parsed_body['person']).to include('baptism_date' => '2010', 'baptism_place' => 'Odesa')
    expect(response.parsed_body['godparents']).to eq(
      [{ 'id' => godfather.uuid, 'name' => 'Oleg Morozov', 'deleted' => false }]
    )

    get "/api/people/#{godfather.uuid}/profile"
    expect(response.parsed_body['godchildren'].pluck('id')).to eq([child.uuid])
  end

  it 'ignores a godparents value that is not a list' do
    child.replace_godparents!([{ name: 'Aunt Olga' }])

    patch "/api/people/#{child.uuid}", params: { person: { godparents: 'Aunt Olga' } }, as: :json

    expect(response).to have_http_status(:ok)
    expect(child.godparent_links.reload.sole.name).to eq 'Aunt Olga'
  end

  it 'clears godparents when the request sends an empty list' do
    child.replace_godparents!([{ name: 'Aunt Olga' }])

    patch "/api/people/#{child.uuid}", params: { person: { godparents: [] } }, as: :json

    expect(response).to have_http_status(:ok)
    expect(child.godparent_links.reload).to be_empty
  end

  it 'leaves baptism details unchanged when the request omits them' do
    child.update!(baptism_date: '2010', baptism_place: 'Odesa')
    child.replace_godparents!([{ name: 'Aunt Olga' }])

    patch "/api/people/#{child.uuid}", params: { person: { city: 'Odesa' } }

    expect(child.reload).to have_attributes(baptism_date: '2010', baptism_place: 'Odesa')
    expect(child.godparent_links.sole.name).to eq 'Aunt Olga'
  end

  it 'keeps a godparent name after that person is hard-deleted' do
    child.replace_godparents!([{ person_id: godfather.uuid }])

    delete "/api/people/#{godfather.uuid}/hard_delete"

    get "/api/people/#{child.uuid}"
    expect(response.parsed_body['godparents']).to eq(
      [{ 'id' => nil, 'name' => 'Oleg Morozov', 'deleted' => false }]
    )
  end
end
