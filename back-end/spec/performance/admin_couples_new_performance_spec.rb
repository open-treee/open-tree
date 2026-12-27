# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ActiveAdmin couple new page performance' do
  let(:admin_user) { FactoryBot.create(:admin_user) }

  before do
    sign_in admin_user, scope: :admin_user

    parent = nil
    200.times do
      man = FactoryBot.create(:person, gender: 'male', father: parent&.man, mother: parent&.woman)
      parent = FactoryBot.create(:couple, man:)
    end
  end

  describe 'GET /couples/new' do
    subject { get new_couple_path }

    it 'renders the form for a signed-in admin' do
      subject

      expect(response).to have_http_status(:ok)
    end

    it 'renders the form within budget' do
      expect { subject }.to perform_under(200).ms.warmup(1).times.sample(5).times
    end

    it 'does not query the people collections at all' do
      subject

      # Person options are fetched over ajax, so the form itself only loads the
      # admin user.
      expect(queries_during { get new_couple_path }).to be <= 2
    end

    it 'does not grow the form unboundedly as couples are added' do
      subject
      baseline = response.body.bytesize

      FactoryBot.create_list(:couple, 10)
      get new_couple_path

      expect(response.body.bytesize).to eq baseline
    end
  end
end
