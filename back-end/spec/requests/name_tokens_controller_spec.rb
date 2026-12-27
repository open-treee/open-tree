require 'rails_helper'

RSpec.describe 'Person name tokens API' do
  let(:person) { FactoryBot.create(:person, first_name: 'Олександр', last_name: 'Журавель') }

  it 'requires an admin session' do
    get api_person_name_tokens_path(person.uuid)
    expect(response).to have_http_status(:unauthorized)

    post api_person_name_tokens_path(person.uuid), params: { names: 'Саша' }
    expect(response).to have_http_status(:unauthorized)
  end

  context 'with an admin session' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'adds searchable aliases once and keeps existing tokens' do
      person.name_tokens.manual.create!(key: 'Шура')
      namesake = FactoryBot.create(:person, first_name: person.first_name, last_name: person.last_name)

      get api_person_name_tokens_path(person.uuid)
      expect(response.parsed_body).to include('name_tokens' => ['шура'], 'csrf_token' => be_present)

      post api_person_name_tokens_path(person.uuid), params: { names: 'Саша, Санька саша' }
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.fetch('name_tokens')).to contain_exactly('саша', 'санька', 'шура')

      post api_person_name_tokens_path(person.uuid), params: { names: 'САША' }
      expect(response).to have_http_status(:ok)
      expect(namesake.name_tokens.manual).to be_empty

      get api_people_path, params: { q: 'Саша Журавель' }
      expect(response.parsed_body.pluck('id')).to eq([person.uuid])
    end

    it 'validates that the input contains a name' do
      post api_person_name_tokens_path(person.uuid), params: { names: ' , ' }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(person.name_tokens.manual).to be_empty
    end

    it 'returns not found for deleted people' do
      person.update!(deleted_at: Time.current)

      post api_person_name_tokens_path(person.uuid), params: { names: 'Саша' }

      expect(response).to have_http_status(:not_found)
    end
  end
end
