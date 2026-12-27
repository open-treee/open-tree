# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Delete couple' do
  let(:admin_user) { FactoryBot.create(:admin_user) }
  let(:couple) { FactoryBot.create(:couple) }

  before do
    driven_by(:rack_test)
    sign_in(admin_user, scope: :admin_user)
  end

  describe 'deleting from show page' do
    it 'displays delete action item' do
      visit couple_path(couple)

      expect(page).to have_link 'Delete Couple'
    end

    it 'removes the couple after clicking delete' do
      visit couple_path(couple)

      click_link 'Delete Couple'

      expect(page).to have_text 'Couple was successfully destroyed'
      expect { couple.reload }.to raise_error ActiveRecord::RecordNotFound
    end
  end
end
