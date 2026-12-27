# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::Create do
  it 'creates a man with a couple of his own' do
    person = described_class.call(first_name: 'Ivan', gender: 'male')

    expect(Couple.sole).to have_attributes(man: person, woman: nil)
  end

  it 'creates a woman with a couple of her own' do
    person = described_class.call(first_name: 'Anna', gender: 'female')

    expect(Couple.sole).to have_attributes(man: nil, woman: person)
  end

  it 'puts a person of unknown gender in the man slot' do
    person = described_class.call(first_name: 'Sasha')

    expect(Couple.sole).to have_attributes(man: person, woman: nil)
  end

  it 'names a person without a first name Unknown' do
    person = described_class.call(first_name: ' ', last_name: 'Ivanova', gender: 'female')

    expect(person.first_name).to eq 'Unknown'
  end

  it 'names a person with no attributes Unknown' do
    expect(described_class.call({}).first_name).to eq 'Unknown'
  end

  it 'creates nothing when the person is invalid' do
    expect { described_class.call(first_name: 'Ivan', gender: 'other') }.to raise_error(ActiveRecord::RecordInvalid)
    expect([Person.count, Couple.count]).to eq [0, 0]
  end
end
