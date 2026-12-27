# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::Duplicates do
  let(:father) { FactoryBot.create(:person, first_name: 'Аркадий', last_name: 'Демидко', gender: 'male') }
  let(:person) do
    FactoryBot.create(:person, first_name: 'Светлана', last_name: 'Демидко', birth_date: '1985-04-12', father:)
  end

  def matches = described_class.new(person).matches

  it 'finds a similar name with the same birth date, whatever the alphabet and the date format' do
    twin = FactoryBot.create(:person, first_name: 'Svitlana', last_name: 'Demidko', birth_date: '12 APR 1985')
    FactoryBot.create(:person, first_name: 'Виталий', last_name: 'Громов', birth_date: '1985-04-12')
    FactoryBot.create(:person, first_name: 'Светлана', last_name: 'Демидко', birth_date: '1986-04-12')
    FactoryBot.create(:person, first_name: 'Светлана', last_name: 'Демидко', birth_date: '1985',
                               deleted_at: Time.current)

    expect(matches).to contain_exactly(have_attributes(person: twin, same_birth_date: true))
  end

  it 'finds namesakes whose birth date cannot be compared, those with the same relatives first' do
    FactoryBot.create_list(:person, described_class::NAMESAKE_LIMIT, first_name: 'Светлана', last_name: 'Демидко')
    other_father = FactoryBot.create(:person, first_name: 'Аркадий', last_name: 'Демидко', gender: 'male')
    likely = FactoryBot.create(:person, first_name: 'Светлана', last_name: 'Демидко', father: other_father)

    expect(matches.size).to eq(described_class::NAMESAKE_LIMIT)
    expect(matches.first).to have_attributes(person: likely, same_birth_date: false,
                                             shared_relatives: ['Аркадий Демидко'])
  end

  it 'leaves out the person\'s own ancestors and descendants' do
    person.update!(birth_date: nil)
    FactoryBot.create(:person, first_name: 'Светлана', last_name: 'Демидко', mother: person)

    expect(matches).to be_empty
  end

  it 'finds nothing for a person without a full name' do
    unknown = FactoryBot.create(:person, first_name: Person::UNKNOWN_FIRST_NAME, last_name: 'Демидко')
    FactoryBot.create(:person, first_name: Person::UNKNOWN_FIRST_NAME, last_name: 'Демидко')

    expect(described_class.new(unknown).matches).to be_empty
  end
end
