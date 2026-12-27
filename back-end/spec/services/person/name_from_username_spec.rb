# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::NameFromUsername do
  def person(first_name, last_name)
    FactoryBot.create(:person, first_name:, last_name:)
  end

  before do
    person('Дима', 'Жилов')
    person('Иван', 'Горошков')
  end

  it 'reads a first and a last name written together' do
    expect(described_class.call('dimagoroshkov_10')).to eq(first_name: 'Дима', last_name: 'Горошков')
  end

  it 'reads the names in either order' do
    expect(described_class.call('Zhilov.Dima')).to eq(first_name: 'Дима', last_name: 'Жилов')
  end

  it 'gives each word the role most people have it in' do
    person('Жилов', 'Дима')
    person('Дима', 'Жилов')

    expect(described_class.call('zhilov_dima')).to eq(first_name: 'Дима', last_name: 'Жилов')
  end

  it 'reads a known last name alone' do
    expect(described_class.call('goroshkov.96')).to eq(first_name: nil, last_name: 'Горошков')
  end

  it 'keeps the unknown name next to a known last name in Latin' do
    expect(described_class.call('kseniagoroshkov')).to eq(first_name: 'Ksenia', last_name: 'Горошков')
  end

  it 'reads names the tree keeps in Latin' do
    person('Anna', 'Petrova')

    expect(described_class.call('petrova_anna')).to eq(first_name: 'Anna', last_name: 'Petrova')
  end

  it 'finds no name in a longer word that starts like a first name' do
    expect(described_class.call('ivanka')).to be_nil
  end

  it 'finds no name in a username without known names' do
    person(nil, 'Громов')

    expect(described_class.call('unknown_shop_2022')).to be_nil
  end
end
