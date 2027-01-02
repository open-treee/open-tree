# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: godparent_links
#
#  id           :integer          not null, primary key
#  name         :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  godparent_id :integer
#  person_id    :integer          not null
#
# Indexes
#
#  index_godparent_links_on_godparent_id          (godparent_id)
#  index_godparent_links_on_person_and_godparent  (person_id,godparent_id) UNIQUE WHERE godparent_id IS NOT NULL
#  index_godparent_links_on_person_and_name       (person_id,name) UNIQUE WHERE godparent_id IS NULL
#  index_godparent_links_on_person_id             (person_id)
#
# Foreign Keys
#
#  godparent_id  (godparent_id => people.id) ON DELETE => nullify
#  person_id     (person_id => people.id) ON DELETE => cascade
#
RSpec.describe GodparentLink do
  let(:child) { FactoryBot.create(:person, first_name: 'Mila') }
  let(:godparent) { FactoryBot.create(:person, first_name: 'Oleg', last_name: 'Morozov') }

  it 'links a person in the tree and keeps their name' do
    link = described_class.create!(person: child, godparent:, name: godparent.display_name)

    expect(link.as_api).to eq(id: godparent.uuid, name: 'Oleg Morozov', deleted: false)
  end

  it 'keeps a free-text name when the godparent is not in the tree' do
    link = described_class.create!(person: child, name: ' Aunt Olga ')

    expect(link).to have_attributes(godparent: nil, name: 'Aunt Olga')
    expect(link.as_api).to eq(id: nil, name: 'Aunt Olga', deleted: false)
  end

  it 'refuses the same free-text godparent name twice' do
    described_class.create!(person: child, name: 'Aunt Olga')
    duplicate = described_class.new(person: child, name: 'Aunt Olga')

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:name]).to include('has already been taken')
  end

  it 'refuses the same linked godparent twice' do
    described_class.create!(person: child, godparent:, name: godparent.display_name)
    duplicate = described_class.new(person: child, godparent:, name: godparent.display_name)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:godparent_id]).to include('has already been taken')
  end

  it 'refuses a person as their own godparent' do
    link = described_class.new(person: child, godparent: child, name: child.display_name)

    expect(link).not_to be_valid
    expect(link.errors[:godparent]).to include('cannot be the same person.')
  end

  it 'stores the linked godparent name when none is given' do
    link = described_class.create!(person: child, godparent:)

    expect(link.name).to eq 'Oleg Morozov'
  end

  it 'keeps the stored name after the godparent is hard-deleted' do
    link = described_class.create!(person: child, godparent:, name: godparent.display_name)

    Person::HardDelete.call(godparent)

    expect(link.reload).to have_attributes(godparent_id: nil, name: 'Oleg Morozov')
  end

  it 'hard-deletes a godparent whose name is already stored as free text' do
    described_class.create!(person: child, godparent:, name: godparent.display_name)
    described_class.create!(person: child, name: godparent.display_name)

    Person::HardDelete.call(godparent)

    expect(child.godparent_links.reload.map { |link| [link.godparent_id, link.name] }).to eq [[nil, 'Oleg Morozov']]
  end

  it 'removes the links of a hard-deleted child' do
    FactoryBot.create(:godparent_link, person: child, godparent:, name: godparent.display_name)

    Person::HardDelete.call(child)

    expect(described_class.count).to eq 0
  end
end
