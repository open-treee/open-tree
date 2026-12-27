# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::NameToken::Share do
  def person(first_name, last_name)
    FactoryBot.create(:person, first_name:, last_name:)
  end

  def aliases(record)
    record.name_tokens.manual.pluck(:key)
  end

  let(:olexandr) { person('Олександр', 'Журавель') }
  let(:token) { olexandr.name_tokens.manual.create!(key: 'Саша') }

  it 'adds the word to everyone with the same first name' do
    namesake = person('ОЛЕКСАНДР', 'Громов')
    other = person('Александр', 'Журавель')

    expect(described_class.call(token, 'first_name')).to eq(1)
    expect([aliases(namesake), aliases(other)]).to eq([['саша'], []])
  end

  it 'adds the word to everyone with the same last name' do
    relative = person('Анастасия', 'Журавель')
    namesake = person('Олександр', 'Громов')

    expect(described_class.call(token, 'last_name')).to eq(1)
    expect([aliases(relative), aliases(namesake)]).to eq([['саша'], []])
  end

  it 'needs the whole name to match' do
    double = person('Олександр-Іван', 'Громов')

    expect(described_class.call(token, 'first_name')).to eq(0)
    expect(aliases(double)).to eq([])
  end

  it 'skips people who already have the word' do
    namesake = person('Олександр', 'Громов')
    namesake.name_tokens.manual.create!(key: 'Саша')

    expect(described_class.call(token, 'first_name')).to eq(0)
    expect(aliases(namesake)).to eq(['саша'])
  end

  it 'adds nothing when the person has no such name' do
    nameless = FactoryBot.create(:person, first_name: 'Олександр', last_name: nil)
    FactoryBot.create(:person, first_name: 'Іван', last_name: nil)

    expect(described_class.call(nameless.name_tokens.manual.create!(key: 'Саша'), 'last_name')).to eq(0)
  end
end
