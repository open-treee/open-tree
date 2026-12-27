# frozen_string_literal: true

require 'rails_helper'

# The client draws the couple tree from /api/couples, so what the forms save through the
# Person API must show there (docs/epics/multiple-spouses.md, T4, T5 and T7).
RSpec.describe 'Person API writes in the current couple tree' do
  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  def json
    response.parsed_body
  end

  def create_person(**attributes)
    post '/api/people', params: { person: attributes }
    expect(response).to have_http_status(:ok)
    json.fetch('id')
  end

  def marry(person_id, **params)
    post "/api/people/#{person_id}/couples", params: params
    expect(response).to have_http_status(:ok)
    json.fetch('id')
  end

  # The family under a couple as "Man & Woman" names, children nested.
  def family(couple_id)
    get "/api/couples/#{couple_id}"
    names = lambda do |node|
      label = %w[man woman].filter_map { |role| node.dig('attributes', role, 'first_name') }.join(' & ')
      label = 'partners' if node.dig('attributes', 'partners')
      node['children'] ? { label => node['children'].map(&names) } : label
    end
    names.call(json)
  end

  # A couple of new people; the man is the child of `parents` when given.
  def pair(man, woman, parents = nil)
    man = Person.create!(first_name: man, gender: 'male', father: parents&.man, mother: parents&.woman)
    Couple.create!(man:, woman: Person.create!(first_name: woman, gender: 'female'))
  end

  let(:parents) { pair('Petr', 'Vera') }
  let(:ivan) { pair('Ivan', 'Anna', parents).man.uuid }

  it 'shows a second wife as another couple of the same Ivan, with her own child' do
    olga_couple = marry(ivan, partner: { first_name: 'Olga', gender: 'female' })
    olga = Person.find_by!(first_name: 'Olga').uuid
    create_person(first_name: 'Boris', gender: 'male', father_id: ivan, mother_id: olga)

    expect(family(parents.uuid)).to eq('Petr & Vera' => ['Ivan & Anna', { 'Ivan & Olga' => ['Boris'] }])
    expect(Person.where(first_name: 'Ivan').count).to eq(1)
    expect(olga_couple).to eq(Couple.find_by!(woman: Person.find_by!(uuid: olga)).uuid)
  end

  it 'pairs a single person in place and leaves no empty card for an existing partner' do
    solo = create_person(first_name: 'Solo', gender: 'male')
    maria = create_person(first_name: 'Maria', gender: 'female')

    expect { marry(solo, partner_id: maria) }.to change(Couple, :count).by(-1)

    get '/api/couples'
    expect(json.pluck('name')).to include('Solo & Maria Family')
    expect(json.pluck('name')).not_to include('Maria Family')
  end

  it 'puts a child with an unknown mother under Ivan alone' do
    create_person(first_name: 'Lev', gender: 'male', father_id: ivan)

    expect(family(parents.uuid)).to eq('Petr & Vera' => ['Ivan & Anna', { 'Ivan' => ['Lev'] }])
  end

  it 'moves a child when the parents are corrected, without a new child' do
    marry(ivan, partner: { first_name: 'Olga', gender: 'female' })
    anna, olga = %w[Anna Olga].map { |name| Person.find_by!(first_name: name).uuid }
    boris = create_person(first_name: 'Boris', gender: 'male', father_id: ivan, mother_id: olga)

    patch "/api/people/#{boris}", params: { person: { mother_id: anna } }

    expect(family(parents.uuid)).to eq('Petr & Vera' => [{ 'Ivan & Anna' => ['Boris'] }, 'Ivan & Olga'])
    expect(Person.where(first_name: 'Boris').count).to eq(1)
  end

  it 'saves contacts that the card in the couple tree shows' do
    contacts = { phone: '+7 900 000-00-00', instagram_urls: %w[https://instagram.com/ivan https://instagram.com/ivan_new],
                 facebook_urls: %w[https://facebook.com/ivan.old https://www.facebook.com/profile.php?id=7],
                 telegram_url: 'https://t.me/ivan' }

    patch "/api/people/#{ivan}", params: { person: contacts }

    get "/api/couples/#{parents.uuid}"
    expect(json.dig('children', 0, 'attributes', 'man')).to include(contacts.stringify_keys)
  end

  it 'rejects a contact link that is not a web address' do
    patch "/api/people/#{ivan}", params: { person: { instagram_urls: ['javascript:alert(1)'] } }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(Person.find_by!(uuid: ivan).instagram_urls).to be_empty

    patch "/api/people/#{ivan}", params: { person: { facebook_urls: ['javascript:alert(1)'] } }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(Person.find_by!(uuid: ivan).facebook_urls).to be_empty
  end

  it 'lists couples with partners on the person and finds people by name' do
    marry(ivan, partner: { first_name: 'Olga', gender: 'female' })

    get "/api/people/#{ivan}"
    expect(json['couples'].map { |couple| couple.dig('partner', 'first_name') }).to eq(%w[Anna Olga])

    get '/api/people', params: { q: 'iv' }
    expect(json.pluck('first_name')).to eq(%w[Ivan])
  end

  it 'finds people whose name contains a LIKE wildcard' do
    FactoryBot.create(:person, first_name: 'A_B')

    get '/api/people', params: { q: 'a_b' }
    expect(json.pluck('first_name')).to eq(%w[A_B])
  end

  it 'gives every card in the couple tree its person id' do
    ivan
    get "/api/couples/#{parents.uuid}"

    expect(json.dig('children', 0, 'attributes', 'man', 'person_id')).to eq(ivan)
  end

  it "shows every couple of a root person without parents in that person's order" do
    root = pair('Ivan', 'Anna')
    ivan = root.man.uuid
    olga_couple = marry(ivan, partner: { first_name: 'Olga', gender: 'female' })
    expect(family(root.uuid)).to eq('partners' => ['Ivan & Anna', 'Ivan & Olga'])

    patch "/api/people/#{ivan}/couples/#{olga_couple}", params: { couple: { position: 1 } }

    expect(family(root.uuid)).to eq('partners' => ['Ivan & Olga', 'Ivan & Anna'])
    expect(family(olga_couple)).to eq('partners' => ['Ivan & Olga', 'Ivan & Anna'])
  end

  it "keeps a person's couples together among siblings, in that person's order" do
    ivan
    pair('Oleg', 'Nina', parents)
    olga_couple = marry(ivan, partner: { first_name: 'Olga', gender: 'female' })
    patch "/api/people/#{ivan}/couples/#{olga_couple}", params: { couple: { position: 1 } }

    expect(family(parents.uuid)).to eq('Petr & Vera' => ['Ivan & Olga', 'Ivan & Anna', 'Oleg & Nina'])
  end

  # T7 regression: the epic's scenario end to end through the endpoints the client calls.
  it 'keeps several spouses, their children, delete/restore and a GEDCOM round trip together' do
    anna = Person.find_by!(uuid: ivan).couples.first.woman.uuid
    maria = Person.find_by!(uuid: create_person(first_name: 'Maria', gender: 'female')).uuid
    marry(ivan, partner_id: maria)
    marry(ivan, partner: { first_name: 'Elena', gender: 'female' })
    create_person(first_name: 'Petr', gender: 'male', father_id: ivan, mother_id: anna)
    create_person(first_name: 'Olga', gender: 'female', father_id: ivan, mother_id: maria)
    boris = create_person(first_name: 'Boris', gender: 'male')
    marry(anna, partner_id: boris)
    create_person(first_name: 'Half', gender: 'male', father_id: boris, mother_id: anna)
    tree = { 'Petr & Vera' => [{ 'Ivan & Anna' => ['Petr'] }, { 'Ivan & Maria' => ['Olga'] }, 'Ivan & Elena'] }
    expect(family(parents.uuid)).to eq(tree)

    delete "/api/people/#{ivan}"
    get "/api/couples/#{parents.uuid}"
    expect(json.dig('children', 0, 'attributes', 'man')).to include('deleted' => true, 'person_id' => ivan)
    post "/api/people/#{ivan}/restore"
    expect(family(parents.uuid)).to eq(tree)

    get "/api/gedcom/export/#{parents.uuid}"
    gedcom = response.body
    Person.delete_all
    Couple.delete_all
    file = Rack::Test::UploadedFile.new(StringIO.new(gedcom), 'text/plain', original_filename: 'family.ged')
    post '/api/gedcom/import', params: { file: }
    expect(family(json.fetch('root_id'))).to eq(tree)
    expect(Person.where(first_name: 'Ivan').count).to eq(1)
  end
end
