# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API' do
  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  def person(first_name, gender = 'male', **attributes)
    FactoryBot.create(:person, first_name:, gender:, **attributes)
  end

  def couple(man = nil, woman = nil)
    Couple.create!(man:, woman:)
  end

  describe 'couples endpoints' do
    it 'creates and reads a family tree through the API' do
      post '/api/couples', params: {
        couple: {
          man: { first_name: 'Ada', last_name: 'Lovelace' },
          woman: { first_name: 'Charles', last_name: 'Babbage', maiden_name: 'Byron' }
        }
      }

      expect(response).to have_http_status(:ok)
      root_id = response.parsed_body.fetch('id')
      expect(root_id).to eq(Couple.last.uuid)

      get '/api/couples'
      expect(response.parsed_body).to include(
        { 'id' => root_id, 'name' => 'Ada Lovelace & Charles Babbage Family',
          'people' => [a_hash_including('name' => 'Ada Lovelace', 'avatar_url' => nil),
                       a_hash_including('name' => 'Charles Babbage', 'avatar_url' => nil)] }
      )

      get "/api/couples/#{root_id}"
      tree = response.parsed_body
      expect(tree.fetch('id')).to eq(root_id)
      expect(tree.dig('attributes', 'man', 'first_name')).to eq('Ada')
      expect(tree.dig('attributes', 'woman', 'last_name')).to eq('Babbage')
      expect(tree.dig('attributes', 'woman', 'maiden_name')).to eq('Byron')
      expect(Couple.last.woman).to have_attributes(maiden_name: 'Byron', gender: 'female')

      get "/api/couples/#{Couple.last.id}"
      expect(response).to have_http_status(:not_found)
    end

    it 'uses Unknown when a new person in a couple has no first name' do
      post '/api/couples', params: { couple: { man: { first_name: '', last_name: '' } } }

      expect(response).to have_http_status(:ok)
      expect(Couple.sole.man).to have_attributes(first_name: 'Unknown', last_name: '')
    end

    it 'lists descendant couples as available tree roots' do
      parent = FactoryBot.create(:couple)
      child = couple(person('Sasha', father: parent.man, mother: parent.woman))

      get '/api/couples'

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include(a_hash_including('id' => child.uuid, 'name' => 'Sasha Family'))
    end

    it 'lists each family with its partners photos, leaving out deleted partners' do
      ivan = person('Ivan')
      ivan.avatar.attach(io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'avatar.jpg')
      family = couple(ivan, person('Anna', 'female', deleted_at: Time.current))

      get '/api/couples'

      people = response.parsed_body.find { |each| each['id'] == family.uuid }['people']
      expect(people).to match [a_hash_including('name' => 'Ivan', 'avatar_url' => a_string_including('avatar.jpg'))]
    end

    it 'searches families by the names of both partners, best match first' do
      exact = couple(person('Павел', 'male', last_name: 'Иванов'), person('Полина', 'female', last_name: 'Иванова'))
      started = couple(person('Павелин', 'male'), person('Полина', 'female'))
      couple(person('Пётр', 'male'), person('Полина', 'female'))

      get '/api/couples', params: { q: 'полина ПАВЕЛ' }

      expect(response.parsed_body.pluck('id')).to eq([exact.uuid, started.uuid])
      expect(response.parsed_body.first['people'].pluck('name')).to eq(['Павел Иванов', 'Полина Иванова'])
    end

    it 'finds a family by the married and the maiden name of the wife' do
      julia = person('Лиля', 'female', last_name: 'Иванова', maiden_name: 'Ландышев', birth_date: '1987')
      family = couple(person('Павел', 'male', last_name: 'Иванов'), julia)

      ['Иванова Лиля', 'Ландышева Лиля'].each do |query|
        get '/api/couples', params: { q: query }

        expect(response.parsed_body.pluck('id')).to eq([family.uuid])
        expect(response.parsed_body.first['people'].last)
          .to include('name' => 'Лиля Иванова', 'maiden_name' => 'Ландышев', 'birth_date' => '1987')
      end
    end

    it 'creates a child couple under a parent couple' do
      parent = FactoryBot.create(:couple)

      post '/api/couples', params: {
        relationship_type: 'child', parent_role: 'woman', parent_id: parent.uuid,
        couple: { man: { first_name: 'husband' }, woman: { first_name: 'daughter' } }
      }

      expect(response).to have_http_status(:ok)
      daughter = Person.find_by!(first_name: 'Daughter')
      expect(daughter.slice(:father_id, :mother_id)).to eq('father_id' => parent.man_id, 'mother_id' => parent.woman_id)
      expect(response.parsed_body.dig('attributes', 'woman_parent_id')).to eq(parent.uuid)
    end

    it 'rejects a child couple without a person on the child side' do
      parent = FactoryBot.create(:couple)

      expect do
        post '/api/couples', params: {
          relationship_type: 'child', parent_role: 'man', parent_id: parent.uuid,
          couple: { woman: { first_name: 'Wife' } }
        }
      end.not_to change(Couple, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.fetch('error')).to eq('Enter a name for the child.')
      expect(Person.where(first_name: 'Wife')).to be_empty
    end

    it 'creates a parent relationship through the API' do
      child = couple(nil, person('Child', 'female'))

      post '/api/couples', params: {
        relationship_type: 'parent',
        child_id: child.uuid,
        parent_role: 'woman',
        couple: { woman: { first_name: 'Mother' } }
      }

      expect(response).to have_http_status(:ok)
      parent_id = response.parsed_body.fetch('id')
      expect(child.woman.reload.mother.first_name).to eq('Mother')
      attributes = response.parsed_body.fetch('children').first.fetch('attributes')
      expect(attributes.fetch('active_parent_id')).to eq(parent_id)
      expect(attributes.fetch('woman_parent_id')).to eq(parent_id)
      expect(attributes.dig('woman', 'native')).to be(true)
    end

    it 'does not replace parents a person already has' do
      parent = FactoryBot.create(:couple)
      child = couple(person('Child', father: parent.man, mother: parent.woman))

      post '/api/couples', params: {
        relationship_type: 'parent', child_id: child.uuid, parent_role: 'man',
        couple: { man: { first_name: 'Other' } }
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.fetch('error')).to eq('This person already has parents.')
      expect(child.man.reload.father).to eq(parent.man)
      expect(Person.where(first_name: 'Other')).to be_empty
    end

    it 'shows the person photo in family trees' do
      couple = FactoryBot.create(:couple)
      couple.man.avatar.attach(fixture_file_upload(Rails.root.join('spec/fixtures/avatar.jpg'), 'image/jpeg'))

      get "/api/couples/#{couple.uuid}"

      expect(response).to have_http_status(:ok)
      expected_url = rails_blob_url(couple.man.avatar, host: request.base_url)
      expect(response.parsed_body.dig('attributes', 'man', 'avatar_url')).to eq(expected_url)
    end

    it 'keeps a soft deleted person, their partner and descendants in the tree' do
      couple = FactoryBot.create(:couple)
      child = couple(person('Child', father: couple.man, mother: couple.woman))

      delete "/api/people/#{couple.man.uuid}"

      get "/api/couples/#{couple.uuid}"
      expect(response.parsed_body.dig('attributes', 'man')).to eq('deleted' => true, 'person_id' => couple.man.uuid)
      expect(response.parsed_body.dig('attributes', 'woman', 'first_name')).to eq(couple.woman.first_name)
      expect(response.parsed_body.dig('children', 0, 'id')).to eq(child.uuid)
    end

    it 'keeps a deleted couple in the tree and allows filling both people again' do
      couple = FactoryBot.create(:couple)
      couple.man.update!(deleted_at: Time.current)
      couple.woman.update!(deleted_at: Time.current)
      woman = couple.woman

      get "/api/couples/#{couple.uuid}"
      expect(response.parsed_body.dig('attributes', 'man', 'deleted')).to be(true)
      expect(response.parsed_body.dig('attributes', 'woman', 'deleted')).to be(true)

      patch "/api/couples/#{couple.uuid}", params: {
        couple: { man: { first_name: 'New Man' }, woman: { first_name: 'New Woman', maiden_name: 'Original' } }
      }

      expect(response).to have_http_status(:ok)
      expect(couple.reload.man).to have_attributes(first_name: 'New Man', deleted_at: nil)
      expect(couple.woman).to have_attributes(id: woman.id, first_name: 'New Woman', maiden_name: 'Original',
                                              deleted_at: nil)
    end

    it 'adds a person to an empty role of a couple' do
      couple = couple(person('Ivan'))

      patch "/api/couples/#{couple.uuid}", params: { couple: { woman: { first_name: 'Maria' } } }

      expect(response).to have_http_status(:ok)
      expect(couple.reload.woman).to have_attributes(first_name: 'Maria', gender: 'female')
    end

    it 'creates a father and puts the mother in the same parent couple' do
      child = FactoryBot.create(:couple)

      post "/api/couples/#{child.uuid}/relatives", params: {
        person_role: 'man',
        relationship: 'father',
        person: { first_name: 'Father' }
      }

      expect(response).to have_http_status(:ok)
      father = child.man.reload.father
      expect(father).to have_attributes(first_name: 'Father', gender: 'male')
      parent = Couple.find_by!(man: father, woman: nil)

      expect do
        post "/api/couples/#{child.uuid}/relatives", params: {
          person_role: 'man',
          relationship: 'mother',
          person: { first_name: 'Mother' }
        }
      end.not_to change(Couple, :count)

      expect(response).to have_http_status(:ok)
      expect(parent.reload.woman).to eq(child.man.reload.mother)
      expect(parent.woman.first_name).to eq('Mother')

      post "/api/couples/#{child.uuid}/relatives", params: {
        person_role: 'man', relationship: 'mother', person: { first_name: 'Second' }
      }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.fetch('error')).to eq('Mother already exists.')
    end

    it 'connects an existing family as the selected persons parents' do
      child = FactoryBot.create(:couple)
      parent = FactoryBot.create(:couple)

      post "/api/couples/#{child.uuid}/relatives", params: {
        person_role: 'woman',
        existing_family_id: parent.uuid
      }

      expect(response).to have_http_status(:ok)
      expect(child.woman.reload.slice(:father_id, :mother_id).values).to eq([parent.man_id, parent.woman_id])
      expect(response.parsed_body).to include('relative_id' => parent.uuid)
    end

    it 'rejects an existing child family as a parent' do
      parent = FactoryBot.create(:couple)
      child = couple(person('Child', father: parent.man, mother: parent.woman))

      post "/api/couples/#{parent.uuid}/relatives", params: {
        person_role: 'man',
        existing_family_id: child.uuid
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.fetch('error')).to eq('A person cannot be their own ancestor.')
      expect(parent.man.reload.father).to be_nil
    end

    it 'creates brothers and sisters with the selected persons parents' do
      parent = FactoryBot.create(:couple)
      selected_couple = couple(nil, person('Selected', 'female', father: parent.man, mother: parent.woman))

      %w[brother sister].each do |relationship|
        post "/api/couples/#{selected_couple.uuid}/relatives", params: {
          person_role: 'woman', relationship:, person: { first_name: relationship.capitalize }
        }
        expect(response).to have_http_status(:ok)
      end

      expect(parent.children.order(:id).map { |child| [child.first_name, child.gender, child.couples.size] })
        .to eq([['Selected', 'female', 1], ['Brother', 'male', 1], ['Sister', 'female', 1]])
    end

    it 'creates sons and daughters under the selected couple' do
      parent = FactoryBot.create(:couple)

      post "/api/couples/#{parent.uuid}/relatives", params: {
        person_role: 'man', relationship: 'son', person: { first_name: 'Son' }
      }
      expect(response).to have_http_status(:ok)

      post "/api/couples/#{parent.uuid}/relatives", params: {
        person_role: 'woman', relationship: 'daughter', person: { first_name: 'Daughter', maiden_name: 'Original' }
      }
      expect(response).to have_http_status(:ok)

      daughter = Person.find_by!(uuid: response.parsed_body.fetch('relative_id'))
      expect(daughter).to have_attributes(maiden_name: 'Original', gender: 'female', father_id: parent.man_id)
      expect(parent.children.pluck(:first_name)).to contain_exactly('Son', 'Daughter')
    end

    it 'creates an adopted daughter raised by the selected couple' do
      parent = FactoryBot.create(:couple)

      post "/api/couples/#{parent.uuid}/relatives", params: {
        person_role: 'woman', relationship: 'daughter', person: { first_name: 'Foster', adopted: true }
      }
      expect(response).to have_http_status(:ok)

      daughter = Person.find_by!(uuid: response.parsed_body.fetch('relative_id'))
      expect(daughter).to have_attributes(adopted: true, father_id: parent.man_id, mother_id: parent.woman_id)

      get "/api/couples/#{parent.uuid}"
      child = response.parsed_body.fetch('children').sole.dig('attributes', 'woman')
      expect(child).to include('first_name' => 'Foster', 'adopted' => true)
    end

    it 'asks for a parent before a sibling of a person with no parents' do
      couple = FactoryBot.create(:couple)

      post "/api/couples/#{couple.uuid}/relatives", params: {
        person_role: 'man', relationship: 'sister', person: { first_name: 'Sister' }
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.fetch('error')).to eq('Add a parent first.')
    end
  end

  describe 'hard delete' do
    it 'removes the person and the couple left empty, and keeps the partner' do
      ivan = person('Ivan')
      anna = person('Anna', 'female')
      own_couple = couple(nil, anna)
      family = couple(ivan, anna)

      delete "/api/people/#{anna.uuid}/hard_delete"

      expect(response).to have_http_status(:no_content)
      expect(Person.exists?(anna.id)).to be false
      expect(Couple.exists?(own_couple.id)).to be false
      expect(family.reload).to have_attributes(man: ivan, woman: nil)
    end
  end

  describe 'deceased' do
    it 'marks a person as deceased without a date and shows it on their tree card' do
      ivan = person('Ivan')
      family = couple(ivan)

      patch "/api/people/#{ivan.uuid}", params: { person: { deceased: true } }
      expect(response.parsed_body).to include('deceased' => true, 'end_date' => nil)

      get "/api/couples/#{family.uuid}"
      expect(response.parsed_body.dig('attributes', 'man', 'deceased')).to be true
    end
  end

  describe 'city' do
    it 'is saved through the API and shown on the person and on their tree card' do
      ivan = person('Ivan')
      family = couple(ivan)

      patch "/api/people/#{ivan.uuid}", params: { person: { city: 'Odesa' } }
      expect(response.parsed_body['city']).to eq 'Odesa'

      get "/api/couples/#{family.uuid}"
      expect(response.parsed_body.dig('attributes', 'man', 'city')).to eq 'Odesa'
    end
  end

  describe 'place of birth' do
    it 'is saved through the API and shown on the person and on their tree card' do
      ivan = person('Ivan')
      family = couple(ivan)

      patch "/api/people/#{ivan.uuid}", params: { person: { birth_place: 'Солнечное' } }
      expect(response.parsed_body['birth_place']).to eq 'Солнечное'

      get "/api/couples/#{family.uuid}"
      expect(response.parsed_body.dig('attributes', 'man', 'birth_place')).to eq 'Солнечное'
    end
  end

  describe 'third name' do
    it 'is saved through the API and shown on the person and on their tree card' do
      ivan = person('Ivan')
      family = couple(ivan)

      patch "/api/people/#{ivan.uuid}", params: { person: { third_name: 'Petrovich' } }
      expect(response.parsed_body['third_name']).to eq 'Petrovich'

      get "/api/couples/#{family.uuid}"
      expect(response.parsed_body.dig('attributes', 'man', 'third_name')).to eq 'Petrovich'
    end
  end

  describe 'GEDCOM endpoints' do
    it 'imports a GEDCOM file and returns root ids' do
      root = FactoryBot.create(:couple)
      child = couple(person('Child', father: root.man, mother: root.woman))
      allow(GedcomImporter).to receive(:import!).and_return([root.id, child.id])

      file = Rack::Test::UploadedFile.new(
        StringIO.new('0 HEAD\n0 TRLR'),
        'text/plain',
        original_filename: 'family.ged'
      )
      post '/api/gedcom/import', params: { file: file }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq(
        'root_id' => root.uuid,
        'root_ids' => [root.uuid]
      )
    end

    it 'exports a couple as a downloadable GEDCOM file' do
      couple = FactoryBot.create(:couple)
      exporter = instance_double(GedcomExporter, to_gedcom: "0 HEAD\n0 TRLR")
      allow(GedcomExporter).to receive(:new).with(couple).and_return(exporter)

      get "/api/gedcom/export/#{couple.uuid}"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('text/plain')
      expect(response.body).to eq("0 HEAD\n0 TRLR")
      expect(response.headers['Content-Disposition']).to include("family-#{couple.uuid}.ged")
    end
  end
end
