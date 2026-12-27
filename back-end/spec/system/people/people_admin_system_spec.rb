# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'People in ActiveAdmin' do
  let(:admin_user) { FactoryBot.create(:admin_user) }
  let(:ivan) { FactoryBot.create(:person, first_name: 'Ivan', gender: 'male') }

  before do
    driven_by(:rack_test)
    sign_in(admin_user, scope: :admin_user)
  end

  it 'creates a person' do
    visit new_person_path
    fill_in 'person_first_name', with: 'Anna'
    fill_in 'person_birth_date', with: '1950'
    select 'female', from: 'person_gender'
    attach_file 'person_avatar', Rails.root.join('spec/fixtures/avatar.jpg')
    click_button 'Create Person'

    expect(page).to have_text 'Person was successfully created'
    expect(Person.last).to have_attributes(first_name: 'Anna', birth_date: '1950', gender: 'female')
    expect(Person.last.avatar).to be_attached
  end

  it 'shows every couple and child of a person with several wives' do
    wives = %w[Maria Olga].map { |name| FactoryBot.create(:person, first_name: name, gender: 'female') }
    wives.each_with_index { |wife, i| Couple.create!(man: ivan, woman: wife, man_position: i) }
    FactoryBot.create(:person, first_name: 'Petr', father: ivan, mother: wives.last)

    visit person_path(ivan)

    within('.panel', text: 'Couples') { expect(page).to have_text('Maria').and have_text('Olga') }
    within('.panel', text: 'Children') { expect(page).to have_text('Petr') }
  end

  it 'soft deletes and restores a person, keeping their couples and children' do
    couple = Couple.create!(man: ivan)
    son = FactoryBot.create(:person, father: ivan)

    visit person_path(ivan)
    click_link 'Delete'
    expect(page).to have_text 'Person was deleted.'
    expect(ivan.reload).to be_deleted
    expect([couple.reload.man, son.reload.father]).to eq [ivan, ivan]

    click_link 'Restore'
    expect(page).to have_text 'Person was restored.'
    expect(ivan.reload).not_to be_deleted
  end
end
