# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Create new couple form' do
  let(:admin_user) { FactoryBot.create(:admin_user) }

  before do
    driven_by(:rack_test)
    sign_in(admin_user, scope: :admin_user)
  end

  it 'displays the people and relationship fields' do
    visit couples_path
    click_link 'New Couple'

    %w[man_id woman_id man_position woman_position start_date end_date].each do |field|
      expect(page).to have_field "couple_#{field}"
    end
    expect(page).to have_no_field 'couple_man_first_name'
  end

  it 'creates a couple of two existing people' do
    john = FactoryBot.create(:person, first_name: 'John', gender: 'male')
    jane = FactoryBot.create(:person, first_name: 'Jane', gender: 'female')
    visit new_couple_path

    select john.display_name, from: 'couple_man_id'
    select jane.display_name, from: 'couple_woman_id'
    fill_in 'couple_start_date', with: '1975'
    click_button 'Create Couple'

    expect(page).to have_text 'Couple was successfully created'
    expect(Couple.last).to have_attributes(man: john, woman: jane, start_date: '1975')
  end
end
