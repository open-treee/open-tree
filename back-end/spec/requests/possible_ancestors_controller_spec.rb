require 'rails_helper'

RSpec.describe 'Possible ancestors' do
  let(:father) { FactoryBot.create(:person, gender: 'male') }
  let(:descendant) { FactoryBot.create(:person, gender: 'female', father:) }
  let(:couple) { FactoryBot.create(:couple, woman: descendant) }

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  it 'adds a new man and links an existing woman as possible ancestors of the selected person' do
    woman = FactoryBot.create(:person, first_name: 'Anna', gender: 'female')

    post api_couple_relatives_path(couple.uuid), params: {
      person_role: 'woman', relationship: 'male_ancestor', person: { first_name: 'Ivan' }
    }
    expect(response).to have_http_status(:ok)
    man = Person.find_by!(uuid: response.parsed_body.fetch('relative_id'))
    expect(man).to have_attributes(first_name: 'Ivan', gender: 'male')
    expect(man.couples.sole.man).to eq(man)

    link_woman = { person_role: 'woman', relationship: 'female_ancestor', existing_ancestor_id: woman.uuid }
    expect { post api_couple_relatives_path(couple.uuid), params: link_woman }.not_to change(Person, :count)
    expect(response).to have_http_status(:ok)
    expect { post api_couple_relatives_path(couple.uuid), params: link_woman }.not_to change(PossibleAncestor, :count)
    expect(response).to have_http_status(:ok)

    expect(descendant.reload).to have_attributes(father: father, mother: nil)
    expect(descendant.possible_ancestors).to contain_exactly(man, woman)
    expect(couple.man.possible_ancestors).to be_empty

    get api_couple_path(couple.uuid)
    attributes = response.parsed_body.fetch('attributes')
    expect(attributes.fetch('woman_parent_id')).to eq(father.couples.sole.uuid)
    expect(attributes.dig('woman', 'possible_ancestors')).to contain_exactly(
      hash_including('id' => man.uuid, 'name' => 'Ivan'), hash_including('id' => woman.uuid, 'name' => 'Anna')
    )
  end

  it 'rejects a person as their own possible ancestor or an ancestor of the wrong gender' do
    [descendant, father].each do |invalid_ancestor|
      expect do
        post api_couple_relatives_path(couple.uuid), params: {
          person_role: 'woman', relationship: 'female_ancestor', existing_ancestor_id: invalid_ancestor.uuid
        }
      end.not_to change(PossibleAncestor, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
