# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::SnapshotsController' do
  def json
    response.parsed_body
  end

  it 'asks to sign in' do
    get '/api/snapshot'

    expect(response).to have_http_status(:unauthorized)
  end

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'answers everyone, deleted people included, and every couple with its people' do
      father = FactoryBot.create(:person, first_name: 'Ivan', gender: 'male')
      mother = FactoryBot.create(:person, first_name: 'Anna', gender: 'female', deleted_at: Time.current)
      couple = FactoryBot.create(:couple, man: father, woman: mother, start_date: '1990', man_position: 1)
      child = FactoryBot.create(:person, first_name: 'Petr', father:, mother:)

      get '/api/snapshot'

      expect(response).to have_http_status(:ok)
      people = json.fetch('people').index_by { |person| person['id'] }
      expect(people.keys).to contain_exactly(father.uuid, mother.uuid, child.uuid)
      expect(people[mother.uuid]).to include('first_name' => 'Anna', 'deleted' => true, 'avatar_checksum' => nil)
      expect(people[child.uuid]).to include('father_id' => father.uuid, 'mother_id' => mother.uuid)
      expect(json.fetch('couples')).to include(
        'id' => couple.uuid, 'man_id' => father.uuid, 'woman_id' => mother.uuid,
        'start_date' => '1990', 'end_date' => nil, 'man_position' => 1, 'woman_position' => nil
      )
    end
  end
end
