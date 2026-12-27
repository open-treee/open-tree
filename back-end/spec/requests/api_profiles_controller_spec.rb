# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Person profile' do
  let(:mother) { FactoryBot.create(:person, first_name: 'Анна', gender: 'female') }
  let(:ivan) do
    FactoryBot.create(:person, first_name: 'Иван', last_name: 'Громов', gender: 'male', birth_date: '1954-01-07',
                               birth_place: 'Солнечное', mother:)
  end
  let(:maria) { FactoryBot.create(:person, first_name: 'Мария', last_name: 'Громова', gender: 'female') }

  def json = response.parsed_body

  it 'asks to sign in first' do
    get "/api/people/#{ivan.uuid}/profile"

    expect(response).to have_http_status(:unauthorized)
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'shows the person with parents, marriages, children and grandchildren' do
      couple = FactoryBot.create(:couple, man: ivan, woman: maria, start_date: '1979')
      son = FactoryBot.create(:person, first_name: 'Роман', last_name: 'Громов', father: ivan, mother: maria)
      FactoryBot.create(:person, first_name: 'Удалённый', father: ivan, deleted_at: Time.current)
      grandson = FactoryBot.create(:person, first_name: 'Вадим', father: son)
      unlinked = FactoryBot.create(:person, first_name: 'Яна')
      GrandparentLink.create!(grandparent: ivan, grandchild: unlinked)

      get "/api/people/#{ivan.uuid}/profile"

      expect(json['person']).to include('name' => 'Иван Громов', 'birth_place' => 'Солнечное')
      expect(json['parents'].pluck('id')).to eq([mother.uuid])
      expect(json['marriages']).to match([hash_including('id' => maria.uuid, 'couple_id' => couple.uuid,
                                                             'wedding_date' => '1979')])
      expect(json['children'].pluck('id')).to eq([son.uuid])
      expect(json['grandchildren']).to match([hash_including('id' => grandson.uuid, 'parent_id' => son.uuid),
                                              hash_including('id' => unlinked.uuid, 'parent_id' => nil)])
    end

    it 'suggests duplicates with the relatives that help to tell them apart' do
      twin = FactoryBot.create(:person, first_name: 'Ivan', last_name: 'Gromov', birth_date: '1954', mother:)

      get "/api/people/#{ivan.uuid}/profile"

      expect(json['duplicates']).to match(
        [hash_including('id' => twin.uuid, 'same_birth_date' => true, 'shared_relatives' => [mother.display_name],
                        'relatives' => hash_including('mother' => hash_including('id' => mother.uuid)))]
      )
    end
  end
end
