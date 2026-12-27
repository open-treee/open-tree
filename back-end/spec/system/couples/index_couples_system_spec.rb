# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Couples' do
  let(:admin_user) { FactoryBot.create(:admin_user) }

  before do
    driven_by(:rack_test)
    sign_in(admin_user, scope: :admin_user)
    visit '/'
  end

  it 'has' do
    expect(page).to have_text 'There are no Couples yet'
  end
end
