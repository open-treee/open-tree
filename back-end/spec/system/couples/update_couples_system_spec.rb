# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Update couple' do
  let(:admin_user) { FactoryBot.create(:admin_user) }
  let(:couple) { FactoryBot.create(:couple) }

  before do
    driven_by(:rack_test)
    sign_in(admin_user, scope: :admin_user)
  end

  it 'updates the relationship dates and order' do
    visit edit_couple_path(couple)

    fill_in 'couple_start_date', with: '1975'
    fill_in 'couple_end_date', with: '1990'
    fill_in 'couple_man_position', with: '2'
    click_button 'Update Couple'

    expect(page).to have_text 'Couple was successfully updated'
    expect(couple.reload).to have_attributes(start_date: '1975', end_date: '1990', man_position: 2)
  end

  it 'shows the people and children of the couple' do
    FactoryBot.create(:person, first_name: 'Petr', father: couple.man, mother: couple.woman)

    visit couple_path(couple)

    expect(page).to have_text(couple.man.display_name).and have_text(couple.woman.display_name)
    within('.panel', text: 'Children') { expect(page).to have_text('Petr') }
  end

  describe 'navigating between couples' do
    let!(:first_couple) { FactoryBot.create(:couple) }
    let!(:second_couple) { FactoryBot.create(:couple) }

    it 'navigates to next couple' do
      visit couple_path(first_couple)

      click_link 'Next couple →'

      expect(page).to have_text second_couple.man.display_name
    end
  end
end
