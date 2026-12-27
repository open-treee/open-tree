# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ActiveAdmin people and couple links' do
  include Devise::Test::IntegrationHelpers

  let(:ivan) { FactoryBot.create(:person, first_name: 'Ivan', gender: 'male') }
  let(:admin_user) { FactoryBot.create(:admin_user) }

  before { sign_in admin_user, scope: :admin_user }

  it 'records the admin who created a person' do
    post people_path, params: { person: { first_name: 'Anna', gender: 'female' } }

    expect(Person.last).to have_attributes(created_by: admin_user, edited_by: nil)
  end

  it 'creates a couple for a new person' do
    post people_path, params: { person: { first_name: 'Anna', gender: 'female' } }

    expect(response).to redirect_to person_path(Person.last)
    expect(Couple.sole).to have_attributes(woman: Person.last, man: nil)
  end

  it 'shows validation errors on the form and creates nothing' do
    post people_path, params: { person: { first_name: 'Anna', instagram_urls: 'javascript:alert(1)' } }

    expect(response).to have_http_status :unprocessable_entity
    expect(response.body).to include 'is invalid'
    expect(Couple.count).to eq 0
  end

  it 'saves the third name and shows it on the person page' do
    post people_path, params: { person: { first_name: 'Anna', third_name: 'Ivanovna', gender: 'female' } }
    follow_redirect!

    expect(Person.last.third_name).to eq 'Ivanovna'
    expect(response.body).to include('Third Name (Patronymic)', 'Ivanovna')
  end

  it 'saves the city and shows it on the person page' do
    post people_path, params: { person: { first_name: 'Anna', city: 'Odesa', gender: 'female' } }
    follow_redirect!

    expect(Person.last.city).to eq 'Odesa'
    expect(response.body).to include('City', 'Odesa')
  end

  it 'saves the place of birth and shows it on the person page' do
    post people_path, params: { person: { first_name: 'Anna', birth_place: 'Солнечное', gender: 'female' } }
    follow_redirect!

    expect(Person.last.birth_place).to eq 'Солнечное'
    expect(response.body).to include('Birth Place', 'Солнечное')
  end

  it 'deletes a person completely together with the couple left empty' do
    couple = Couple.create!(man: ivan)

    delete hard_delete_person_path(ivan)

    expect(response).to redirect_to(people_path)
    expect(Person.exists?(ivan.id)).to be false
    expect(Couple.exists?(couple.id)).to be false
  end

  it 'saves several Instagram links typed with commas and shows each' do
    links = 'https://www.instagram.com/anna_old/, https://www.instagram.com/anna_new/'

    post people_path, params: { person: { first_name: 'Anna', instagram_urls: links } }
    follow_redirect!

    expect(Person.last.instagram_urls).to eq %w[https://www.instagram.com/anna_old/ https://www.instagram.com/anna_new/]
    expect(response.body).to include('https://www.instagram.com/anna_old/', 'https://www.instagram.com/anna_new/')
  end

  it 'saves several Facebook links typed with commas and shows each' do
    links = 'https://facebook.com/anna.old, https://www.facebook.com/profile.php?id=7'

    post people_path, params: { person: { first_name: 'Anna', facebook_urls: links } }
    follow_redirect!

    expect(Person.last.facebook_urls).to eq %w[https://facebook.com/anna.old https://www.facebook.com/profile.php?id=7]
    expect(response.body).to include('Facebook Links', 'https://facebook.com/anna.old')
  end

  it 'records the admin who edited a person' do
    patch person_path(ivan), params: { person: { first_name: 'Ivan II' } }

    expect(ivan.reload).to have_attributes(first_name: 'Ivan II', edited_by: admin_user)
  end

  it 'records the admin who soft deleted a person' do
    put toggle_deleted_person_path(ivan)

    expect(ivan.reload.edited_by).to eq admin_user
  end

  it 'records the admin who created a couple' do
    post couples_path, params: { couple: { man_id: ivan.id } }

    expect(Couple.last).to have_attributes(created_by: admin_user, edited_by: nil)
  end

  it 'records the admin who edited a couple' do
    couple = Couple.create!(man: ivan)

    patch couple_path(couple), params: { couple: { start_date: '1975' } }

    expect(couple.reload.edited_by).to eq admin_user
  end

  it 'links people to a couple and edits its period' do
    anna = FactoryBot.create(:person, first_name: 'Anna', gender: 'female')

    patch couple_path(Couple.create!), params: { couple: { man_id: ivan.id, woman_id: anna.id, start_date: '1975' } }

    expect(Couple.last).to have_attributes(man: ivan, woman: anna, start_date: '1975')
    expect(ivan.reload.first_name).to eq 'Ivan'
  end

  it 'shows a cycle as a form error and saves nothing' do
    son = FactoryBot.create(:person, first_name: 'Petr', father: ivan)

    patch person_path(ivan), params: { person: { father_id: son.id } }

    expect(response.body).to include 'A person cannot be their own ancestor.'
    expect(ivan.reload.father).to be_nil
  end

  it 'finds people by a lower-case Cyrillic name start in the pickers' do
    ivan = FactoryBot.create(:person, first_name: 'Иван', last_name: 'Петров')
    FactoryBot.create(:person, first_name: 'Иванна', last_name: 'Сидорова')

    get all_options_people_path, params: { term: 'иван пет' }

    expect(response.parsed_body['results']).to eq [{ 'id' => ivan.id, 'text' => 'Иван Петров' }]
  end

  it 'finds people by name for the parent and partner pickers' do
    ivan
    FactoryBot.create(:person, first_name: 'Olga')

    get all_options_people_path, params: { term: 'iva' }

    expect(response.parsed_body['results']).to eq [{ 'id' => ivan.id, 'text' => 'Ivan' }]
  end
end
