# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: couples
#
#  id             :integer          not null, primary key
#  end_date       :string
#  man_position   :integer
#  start_date     :string
#  uuid           :string           not null
#  woman_position :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  created_by_id  :bigint
#  edited_by_id   :bigint
#  man_id         :bigint
#  woman_id       :bigint
#
# Indexes
#
#  index_couples_on_man_id_and_woman_id  (man_id,woman_id) UNIQUE
#  index_couples_on_uuid                 (uuid) UNIQUE
#  index_couples_on_woman_id             (woman_id)
#
# Foreign Keys
#
#  created_by_id  (created_by_id => admin_users.id)
#  edited_by_id   (edited_by_id => admin_users.id)
#  man_id         (man_id => people.id) ON DELETE => nullify
#  woman_id       (woman_id => people.id) ON DELETE => nullify
#
RSpec.describe Couple do
  describe '.full_name_eq' do
    it "matches a couple by either partner's name" do
      denis = FactoryBot.create(:person, first_name: 'Denis', last_name: 'Postaichuk', gender: 'male')
      anna = FactoryBot.create(:person, first_name: 'Anna', last_name: 'Postaichuk', gender: 'female')
      couple = described_class.create!(man: denis, woman: anna)
      described_class.create!(woman: FactoryBot.create(:person, first_name: 'Maria', gender: 'female'))

      expect(described_class.full_name_eq('denis postaichuk')).to contain_exactly(couple)
      expect(described_class.full_name_eq('Postaichuk Anna')).to contain_exactly(couple)
      expect(described_class.full_name_eq('Postaichuk')).to contain_exactly(couple)
    end
  end

  describe 'documents of a family with one person' do
    let(:father) { FactoryBot.create(:person, gender: 'male') }
    let(:mother) { FactoryBot.create(:person, gender: 'female') }
    let!(:documents) do
      [FactoryBot.create(:document, couple: described_class.create!(man: father)),
       FactoryBot.create(:document, couple: described_class.create!(woman: mother))]
    end

    it 'stay with the family when the two people become a pair' do
      couple = described_class.pair!(father, mother, { man: father, woman: mother })

      expect(described_class.all).to eq [couple]
      expect(couple.documents).to match_array(documents)
    end

    it 'stay with the family when the two people get a child' do
      FactoryBot.create(:person, father:, mother:)

      expect(described_class.sole.documents).to match_array(documents)
    end
  end
end
