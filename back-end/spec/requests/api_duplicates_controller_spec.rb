# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Merging a duplicate' do
  let(:peter) { FactoryBot.create(:person, first_name: 'Peter', last_name: 'Maple', gender: 'male') }
  let(:twin) { FactoryBot.create(:person, first_name: 'Petr', last_name: 'Maple', gender: 'male') }

  def merge(other, **choices)
    delete "/api/people/#{peter.uuid}/duplicates/#{other}", params: { choices: }, as: :json
  end

  it 'asks to sign in first' do
    merge(twin.uuid)

    expect(response).to have_http_status(:unauthorized)
    expect(Person.exists?(twin.id)).to be true
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'merges the duplicate into the person with the chosen values' do
      merge(twin.uuid, first_name: 'b')

      expect(response).to have_http_status(:no_content)
      expect(peter.reload.first_name).to eq('Petr')
      expect(Person.exists?(twin.id)).to be false
    end

    it 'explains why two people cannot be merged' do
      twin.update!(gender: 'female')
      Couple.create!(man: peter, woman: twin)

      merge(twin.uuid)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to include('married to each other')
    end

    it 'finds neither the person themselves nor someone already deleted' do
      twin.update!(deleted_at: Time.current)

      [peter, twin].each do |other|
        merge(other.uuid)
        expect(response).to have_http_status(:not_found)
      end
      expect(Person.count).to eq(2)
    end
  end
end
