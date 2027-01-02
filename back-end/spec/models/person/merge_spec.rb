# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::Merge do
  let(:peter) do
    FactoryBot.create(:person, first_name: 'Peter', last_name: 'Maple', gender: 'male', birth_date: '1958')
  end
  let(:twin) { FactoryBot.create(:person, first_name: 'Petr', last_name: 'Maple', gender: 'male', city: 'Oakville') }
  let(:helen) { FactoryBot.create(:person, first_name: 'Helen', gender: 'female') }

  def merge!(**choices)
    described_class.new(person_a: peter, person_b: twin, choices: choices.stringify_keys).merge!
    peter.reload
  end

  it 'fills the gaps, keeps the chosen values and archives the other person' do
    peter.update!(facebook_urls: ['https://www.facebook.com/peter.maple.example'])
    twin.update!(third_name: 'Arthurovich', deceased: true, facebook_urls: ['https://www.facebook.com/petr.maple.example'])

    merge!(first_name: 'b')

    expect(peter).to have_attributes(
      first_name: 'Petr', birth_date: '1958', city: 'Oakville', third_name: 'Arthurovich', deceased: true,
      facebook_urls: %w[https://www.facebook.com/peter.maple.example https://www.facebook.com/petr.maple.example]
    )
    expect(Person.exists?(twin.id)).to be false
    expect(MergedPerson.sole).to have_attributes(merged_into: peter, original_person_id: twin.id)
  end

  it 'keeps the chosen baptism details and moves the godparents' do
    godparent = FactoryBot.create(:person, first_name: 'Oleg', last_name: 'Morozov')
    peter.update!(baptism_date: '1980', baptism_place: 'Odesa')
    twin.update!(baptism_date: '1981', baptism_place: 'Kyiv')
    peter.replace_godparents!([{ person_id: godparent.uuid }])
    twin.replace_godparents!([{ person_id: godparent.uuid }, { name: 'Aunt Olga' }])

    merge!(baptism_date: 'b', baptism_place: 'b')

    expect(peter).to have_attributes(baptism_date: '1981', baptism_place: 'Kyiv')
    expect(peter.godparents_for_api).to contain_exactly(
      { id: godparent.uuid, name: godparent.display_name, deleted: false },
      { id: nil, name: 'Aunt Olga', deleted: false }
    )
  end

  it 'moves the photos, the documents and the children' do
    photo = FactoryBot.create(:photo, person: twin)
    document = FactoryBot.create(:document, person: twin)
    lucy = FactoryBot.create(:person, first_name: 'Lucy', father: twin, mother: helen)

    merge!

    expect([photo, document].map { |record| record.reload.person }).to all eq(peter)
    expect(lucy.reload.father).to eq(peter)
    expect(peter.couples.sole).to have_attributes(man: peter, woman: helen)
  end

  it 'joins the two marriages with the same spouse and keeps the known wedding date' do
    couple = Couple.create!(man: peter, woman: helen)
    other = Couple.create!(man: twin, woman: helen, start_date: '1984')
    certificate = FactoryBot.create(:document, couple: other)

    merge!

    expect(peter.couples).to eq([couple])
    expect(couple.reload.start_date).to eq('1984')
    expect(certificate.reload.couple).to eq(couple)
  end

  it 'leaves no empty families next to a real one' do
    Couple.create!(man: peter)
    Couple.create!(woman: twin)
    couple = Couple.create!(man: twin, woman: helen)

    merge!

    expect(peter.couples).to eq([couple])
  end

  it 'moves the family of a person recorded with the wrong gender' do
    twin.update!(gender: 'female')
    child = FactoryBot.create(:person, first_name: 'Oliver', mother: twin)

    merge!(gender: 'a')

    expect(peter.gender).to eq('male')
    expect(child.reload).to have_attributes(father: peter, mother: nil)
    expect(peter.couples.sole).to have_attributes(man: peter, woman: nil)
  end

  it 'refuses to merge spouses' do
    twin.update!(gender: 'female')
    Couple.create!(man: peter, woman: twin)

    expect { merge! }.to raise_error(ActiveModel::ValidationError, /married to each other/)
    expect(Person.exists?(twin.id)).to be true
  end

  it 'refuses to merge a person with their ancestor' do
    father = FactoryBot.create(:person, father: twin, gender: 'male')
    peter.update!(father:)

    expect { merge! }.to raise_error(ActiveModel::ValidationError, /ancestor of the other/)
  end
end
