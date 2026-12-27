# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::GenderGuess do
  def guess(first_name: '', last_name: '', **hints)
    described_class.call(first_name:, last_name:, **hints)
  end

  it 'decides when the first name and the surname agree' do
    FactoryBot.create_list(:person, 2, first_name: 'Анна', gender: 'female')

    expect(guess(first_name: 'Анна', last_name: 'Петрова'))
      .to eq(gender: 'female', signals: { first_name: 'female', last_name: 'female' })
  end

  it 'leaves it open when the hints disagree' do
    FactoryBot.create_list(:person, 2, first_name: 'Ksenia', gender: 'female')

    expect(guess(first_name: 'Ksenia', last_name: 'Еремов'))
      .to eq(gender: nil, signals: { first_name: 'female', last_name: 'male' })
  end

  it 'takes no hint from a first name nobody in the tree has' do
    expect(guess(first_name: 'Анна', last_name: 'Петрова')).to eq(gender: nil, signals: { last_name: 'female' })
  end

  it 'needs more than one hint' do
    expect(guess(first_name: 'Руслан')[:gender]).to be_nil
  end

  it 'learns the gender of a first name from the people in the tree' do
    FactoryBot.create_list(:person, 2, first_name: 'Саша', gender: 'female')

    expect(guess(first_name: 'Саша', last_name: 'Жилова')[:gender]).to eq 'female'
  end

  it 'counts the photo only when the face model is sure' do
    expect(guess(last_name: 'Иванов', photo_gender: 'male', photo_probability: 0.93)[:gender]).to eq 'male'
    expect(guess(last_name: 'Иванов', photo_gender: 'male', photo_probability: 0.6)[:gender]).to be_nil
  end

  it 'reads words about family roles in the bio' do
    FactoryBot.create_list(:person, 2, first_name: 'Елена', gender: 'female')

    expect(guess(first_name: 'Елена', bio: "Мама двоих\n📍 Одеса")[:gender]).to eq 'female'
    expect(guess(first_name: 'Елена', bio: 'мама и папа')[:signals]).not_to have_key(:bio)
  end

  it 'gives no hint for the placeholder first name' do
    expect(guess(first_name: 'Unknown', last_name: 'Лисанжи')).to eq(gender: nil, signals: {})
  end
end
