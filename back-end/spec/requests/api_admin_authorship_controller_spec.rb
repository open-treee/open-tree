# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API admin authorship' do
  let(:admin_user) { FactoryBot.create(:admin_user, first_name: 'Olga', last_name: 'Petrova') }
  let(:ivan) { FactoryBot.create(:person, first_name: 'Ivan', gender: 'male') }

  it 'rejects changes without a signed-in admin' do
    patch "/api/people/#{ivan.uuid}", params: { person: { first_name: 'Petr' } }

    expect(response).to have_http_status :unauthorized
    expect(ivan.reload.first_name).to eq 'Ivan'
  end

  context 'with a signed-in admin' do
    before { sign_in admin_user, scope: :admin_user }

    it 'records the admin who created a person and their couple' do
      post '/api/people', params: { person: { first_name: 'Anna', gender: 'female' } }

      anna = Person.find_by!(uuid: response.parsed_body['id'])
      expect(anna.created_by).to eq admin_user
      expect(anna.couples.sole.created_by).to eq admin_user
    end

    it 'records the admin who edited a person' do
      patch "/api/people/#{ivan.uuid}", params: { person: { first_name: 'Petr' } }

      expect(ivan.reload.edited_by).to eq admin_user
      expect(response.parsed_body).to include('edited_by_id' => admin_user.id)
    end

    it 'keeps the creator and editor chosen in the form' do
      other_admin = FactoryBot.create(:admin_user, email: 'editor@example.com')

      patch "/api/people/#{ivan.uuid}",
            params: { person: { first_name: 'Petr', created_by_id: other_admin.id, edited_by_id: other_admin.id } }

      expect(ivan.reload).to have_attributes(created_by: other_admin, edited_by: other_admin)
    end

    it 'records the admin who edited a couple' do
      couple = Couple.create!(man: ivan)

      patch "/api/couples/#{couple.uuid}", params: { couple: { woman: { first_name: 'Maria' } } }

      expect(couple.reload.edited_by).to eq admin_user
      expect(couple.woman.created_by).to eq admin_user
    end

    it 'lists admins for the pickers' do
      get '/api/admin_users'

      expect(response.parsed_body).to eq [{ 'id' => admin_user.id, 'name' => "##{admin_user.id} Olga Petrova" }]
    end
  end
end
