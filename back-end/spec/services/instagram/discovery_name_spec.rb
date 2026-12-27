require 'rails_helper'

RSpec.describe Instagram::DiscoveryName do
  let(:record) { FactoryBot.create(:person, first_name: 'Петар', last_name: 'Йорданов', maiden_name: 'Йорданова') }

  before { record }

  it 'infers the correct order and transliterates a Latin profile name' do
    expect(described_class.call(username: 'nonspecific', display_name: 'Yordanov Ivan'))
      .to eq(first_name: 'Иван', last_name: 'Йорданов', gender: 'male')
  end

  it 'uses a Cyrillic display name and matches a maiden surname already in the tree' do
    expect(described_class.call(username: 'petar_yordanov', display_name: 'Анна Йорданова'))
      .to eq(first_name: 'Анна', last_name: 'Йорданова', gender: 'female')
  end

  it 'recognizes Bulgarian surname spelling and an unfamiliar short first name' do
    FactoryBot.create(:person, last_name: 'Първанова')

    expect(described_class.call(username: 'eva_parvanova', display_name: nil))
      .to eq(first_name: 'Ева', last_name: 'Първанова', gender: 'female')
  end

  it 'falls back to the username when the display name has no matching surname' do
    expect(described_class.call(username: 'petaryordanov_10', display_name: 'A nickname'))
      .to eq(first_name: 'Петар', last_name: 'Йорданов', gender: 'male')
  end

  it 'leaves the first name empty if only the surname is available' do
    expect(described_class.call(username: 'yordanov.10', display_name: nil))
      .to eq(first_name: nil, last_name: 'Йорданов', gender: 'male')
  end

  it 'leaves conflicting gender signals for review' do
    FactoryBot.create_list(:person, 2, first_name: 'Ирина', gender: 'female')

    expect(described_class.call(username: 'irina_yordanov', display_name: nil))
      .to eq(first_name: 'Ирина', last_name: 'Йорданов', gender: nil)
  end

  it 'does not propose a known first name as a surname match' do
    expect(described_class.call(username: 'petar_popov', display_name: 'Петар Попов')).to be_nil
  end
end
