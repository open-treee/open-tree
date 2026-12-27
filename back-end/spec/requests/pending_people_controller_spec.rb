require 'rails_helper'

RSpec.describe 'Pending people API' do
  let(:candidate) { FactoryBot.create(:pending_person, first_name: nil, gender: nil) }

  it 'requires an admin to review pending people' do
    get api_pending_people_path

    expect(response).to have_http_status(:unauthorized)
  end

  context 'with an admin session' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'lists pending people in review order with their stored avatars' do
      Rails.root.join('spec/fixtures/avatar.jpg').open('rb') do |avatar|
        candidate.avatar.attach(io: avatar, filename: avatar.path, content_type: 'image/jpeg')
      end
      FactoryBot.create(:pending_person, rejected_at: Time.current)
      another = FactoryBot.create(:pending_person)

      get api_pending_people_path

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.fetch('candidates')).to match([
        a_hash_including('id' => candidate.id, 'avatar_url' => start_with('/rails/active_storage/')),
        a_hash_including('id' => another.id, 'avatar_url' => nil)
      ])
      expect(response.parsed_body.fetch('csrf_token')).to be_present
    end

    it 'edits the candidate and uses the selected gender when approving' do
      patch api_pending_person_path(candidate), params: { pending_person: { first_name: 'Anna', gender: 'male' } }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include('first_name' => 'Anna', 'gender' => 'male')

      post approve_api_pending_person_path(candidate), params: { gender: 'female' }

      expect(response).to have_http_status(:no_content)
      person = Person.find_by!(first_name: 'Anna', last_name: candidate.last_name)
      expect(person).to have_attributes(gender: 'female', instagram_urls: [candidate.instagram_url])
      expect(person.couples.sole).to have_attributes(woman: person, man: nil)
    end

    it 'keeps approval atomic when the candidate still needs a first name' do
      post approve_api_pending_person_path(candidate), params: { gender: 'male' }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.fetch('error')).to include('First name')
      expect(candidate.reload).to have_attributes(gender: nil, rejected_at: nil)
    end

    it 'records rejection and prevents stale edits' do
      delete api_pending_person_path(candidate)

      expect(response).to have_http_status(:no_content)
      expect(candidate.reload.rejected_at).to be_present

      patch api_pending_person_path(candidate), params: { pending_person: { first_name: 'Anna' } }

      expect(response).to have_http_status(:not_found)
    end

    it 'finds an existing person by maiden name and displays their parents, spouse, children and avatars' do
      father = FactoryBot.create(:person, first_name: 'Dmytro', last_name: 'Koval')
      mother = FactoryBot.create(:person, first_name: 'Olena', last_name: 'Koval')
      person = FactoryBot.create(:person, first_name: 'Anna', last_name: 'Shevchenko', maiden_name: 'Koval', father:, mother:)
      husband = FactoryBot.create(:person, first_name: 'Taras', last_name: 'Shevchenko', gender: 'male')
      child = FactoryBot.create(:person, first_name: 'Ivan', last_name: 'Shevchenko', father: husband, mother: person)
      [person, child].each do |someone|
        Rails.root.join('spec/fixtures/avatar.jpg').open('rb') do |avatar|
          someone.avatar.attach(io: avatar, filename: avatar.path, content_type: 'image/jpeg')
        end
      end

      get api_people_path, params: { q: 'Anna Kov' }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to contain_exactly(a_hash_including(
        'id' => person.uuid, 'first_name' => 'Anna', 'last_name' => 'Shevchenko', 'maiden_name' => 'Koval',
        'avatar_url' => include('/rails/active_storage/'),
        'relatives' => {
          'father' => include('id' => father.uuid, 'name' => 'Dmytro Koval', 'avatar_url' => nil),
          'mother' => include('id' => mother.uuid, 'name' => 'Olena Koval', 'avatar_url' => nil),
          'spouses' => [include('id' => husband.uuid, 'name' => 'Taras Shevchenko', 'avatar_url' => nil)],
          'children' => [
            include('id' => child.uuid, 'name' => 'Ivan Shevchenko', 'avatar_url' => include('/rails/active_storage/'))
          ]
        }
      ))
    end

    it 'links the Instagram account to the selected person and resolves the pending entry' do
      existing_url = 'https://www.instagram.com/another_account/'
      person = FactoryBot.create(:person, first_name: 'Anna', instagram_urls: [existing_url])
      candidate_url = candidate.instagram_url

      expect do
        post assign_api_pending_person_path(candidate), params: { person_uuid: person.uuid }
      end.not_to change(Person, :count)

      expect(response).to have_http_status(:no_content)
      expect(person.reload).to have_attributes(first_name: 'Anna', instagram_urls: [existing_url, candidate_url])
      get api_pending_people_path
      expect(response.parsed_body.fetch('candidates')).to be_empty
    end

    it 'keeps the entry pending if the account belongs to a different person' do
      FactoryBot.create(:person, instagram_urls: [candidate.instagram_url])
      person = FactoryBot.create(:person)

      post assign_api_pending_person_path(candidate), params: { person_uuid: person.uuid }

      expect(response).to have_http_status(:conflict)
      expect(person.reload.instagram_urls).to be_empty
      expect(PendingPerson.awaiting_review).to contain_exactly(candidate)
    end

    it 'suggests full names, similar spellings and maiden names in distinct steps' do
      pending = FactoryBot.create(:pending_person, first_name: 'Анна', last_name: 'Тарасенко')
      exact = FactoryBot.create(:person, first_name: 'АННА', last_name: 'Тарасенко')
      similar = FactoryBot.create(:person, first_name: 'Анна', last_name: 'Тарасевич')
      maiden = FactoryBot.create(:person, first_name: 'Олена', last_name: 'Шевченко', maiden_name: 'Тарасенко')
      FactoryBot.create(:person, first_name: 'Анна', last_name: 'Тарасенко', deleted_at: Time.current)
      FactoryBot.create(:person, first_name: 'Анна', last_name: 'Шевченко')

      get matches_api_pending_person_path(pending), params: { stage: 'full_name' }
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck('id')).to eq([exact.uuid])

      get matches_api_pending_person_path(pending), params: { stage: 'similar_name', exclude: [exact.uuid] }
      expect(response.parsed_body.pluck('id')).to eq([similar.uuid])

      get matches_api_pending_person_path(pending), params: { stage: 'surname', exclude: [exact.uuid, similar.uuid] }
      expect(response.parsed_body.pluck('id')).to eq([maiden.uuid])
      expect(pending.reload.rejected_at).to be_nil
    end

    it 'limits suggestions to surname matches when the first name is unknown' do
      match = FactoryBot.create(:person, last_name: candidate.last_name)
      FactoryBot.create(:person, first_name: candidate.last_name)

      get matches_api_pending_person_path(candidate), params: { stage: 'full_name' }
      expect(response.parsed_body).to be_empty

      get matches_api_pending_person_path(candidate), params: { stage: 'surname' }
      expect(response.parsed_body.pluck('id')).to eq([match.uuid])
    end
  end
end
