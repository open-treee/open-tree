# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::Surname do
  it 'gives the male and female forms of a family name one key' do
    expect(%w[Громов Громова GROMOVA Полянская Лозан🇺🇦].map { |name| described_class.stem(name) })
      .to eq(%w[громов громов gromov полянский лозан])
    expect(described_class.stem('')).to be_nil
  end

  it 'reads the birth name and year of a person' do
    person = Person.new(last_name: 'Иванова', maiden_name: 'Ремчук', birth_date: '18 AUG 1962')

    expect(described_class.birth_stem(person)).to eq('ремчук')
    expect(described_class.stems(person)).to eq(%w[иванов ремчук])
    expect(described_class.birth_year(person)).to eq(1962)
  end
end
