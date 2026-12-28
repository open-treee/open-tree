# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: people
#
#  id                 :integer          not null, primary key
#  adopted            :boolean          default(FALSE), not null
#  baptism_date       :string
#  baptism_place      :string
#  birth_date         :string
#  birth_place        :string
#  city               :string
#  deceased           :boolean          default(FALSE), not null
#  deleted_at         :datetime
#  end_date           :string
#  facebook_urls      :json             not null
#  first_name         :string
#  gender             :string
#  instagram_urls     :json             not null
#  last_name          :string
#  maiden_name        :string
#  odnoklassniki_urls :json             not null
#  phone              :string
#  telegram_url       :string
#  third_name         :string
#  uuid               :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  created_by_id      :bigint
#  edited_by_id       :bigint
#  father_id          :bigint
#  mother_id          :bigint
#
# Indexes
#
#  index_people_on_father_id  (father_id)
#  index_people_on_mother_id  (mother_id)
#  index_people_on_uuid       (uuid) UNIQUE
#
# Foreign Keys
#
#  created_by_id  (created_by_id => admin_users.id)
#  edited_by_id   (edited_by_id => admin_users.id)
#  father_id      (father_id => people.id) ON DELETE => nullify
#  mother_id      (mother_id => people.id) ON DELETE => nullify
#
RSpec.describe Person do
  let(:ivan) { FactoryBot.create(:person, first_name: 'Ivan', gender: 'male') }
  let(:anna) { FactoryBot.create(:person, first_name: 'Anna', gender: 'female') }
  let(:maria) { FactoryBot.create(:person, first_name: 'Maria', gender: 'female') }
  let(:elena) { FactoryBot.create(:person, first_name: 'Elena', gender: 'female') }

  describe 'first name' do
    context 'when blank on creation' do
      let(:record) { FactoryBot.create(:person, first_name: ' ') }

      it 'uses Unknown' do
        expect(record.first_name).to eq('Unknown')
      end
    end

    context 'when cleared on update' do
      let(:record) { FactoryBot.create(:person, first_name: 'Anna') }

      it 'uses Unknown' do
        record.update!(first_name: nil)

        expect(record.first_name).to eq('Unknown')
      end
    end
  end

  describe 'several spouses' do
    it 'links one man to three women without copying him' do
      [anna, maria, elena].each { |wife| Couple.create!(man: ivan, woman: wife) }

      expect(ivan.couples.map(&:woman)).to eq([anna, maria, elena])
      expect(described_class.where(first_name: 'Ivan').count).to eq(1)
    end

    it 'links one woman to three men without copying her' do
      men = FactoryBot.create_list(:person, 3, gender: 'male')
      men.each { |husband| Couple.create!(man: husband, woman: anna) }

      expect(anna.couples.map(&:man)).to eq(men)
    end

    it 'rejects the same pair twice' do
      Couple.create!(man: ivan, woman: anna)

      expect(Couple.new(man: ivan, woman: anna)).not_to be_valid
    end

    it 'rejects a person paired with themselves' do
      expect(Couple.new(man: ivan, woman: ivan)).not_to be_valid
    end
  end

  describe '#couples order' do
    it 'uses the saved position, then the start date, and keeps each partner order separate' do
      with_anna = Couple.create!(man: ivan, woman: anna, start_date: '1990')
      with_maria = Couple.create!(man: ivan, woman: maria, start_date: '1980')
      with_elena = Couple.create!(man: ivan, woman: elena, man_position: 1, woman_position: 3)

      expect(ivan.couples).to eq([with_elena, with_maria, with_anna])
      expect(with_elena.position_for(elena)).to eq(3)
    end
  end

  describe 'parents' do
    it 'allows zero, one or two known parents' do
      expect(FactoryBot.create(:person)).to be_valid
      expect(FactoryBot.create(:person, mother: anna)).to be_valid
      expect(FactoryBot.create(:person, father: ivan, mother: anna)).to be_valid
    end

    it 'finds the children of each couple by both parents' do
      with_anna = Couple.create!(man: ivan, woman: anna)
      with_maria = Couple.create!(man: ivan, woman: maria)
      petr = FactoryBot.create(:person, father: ivan, mother: anna)
      olga = FactoryBot.create(:person, father: ivan, mother: maria)
      FactoryBot.create(:person, father: FactoryBot.create(:person), mother: anna)

      expect(with_anna.common_children).to eq([petr])
      expect(with_maria.common_children).to eq([olga])
    end

    it 'finds no common children while a partner is missing' do
      FactoryBot.create(:person, mother: anna)

      expect(Couple.create!(woman: anna).common_children).to be_empty
      expect(Couple.create!.common_children).to be_empty
    end

    it 'keeps parents when the couple is removed' do
      couple = Couple.create!(man: ivan, woman: anna)
      petr = FactoryBot.create(:person, father: ivan, mother: anna)
      couple.destroy!

      expect(petr.reload).to have_attributes(father: ivan, mother: anna)
    end

    it 'rejects the same person as father and mother' do
      expect(FactoryBot.build(:person, father: ivan, mother: ivan)).not_to be_valid
    end

    it 'rejects a person as their own parent' do
      ivan.father = ivan

      expect(ivan).not_to be_valid
    end

    it 'rejects a descendant as an ancestor' do
      son = FactoryBot.create(:person, father: ivan)
      grandson = FactoryBot.create(:person, father: son)
      ivan.father = grandson

      expect(ivan).not_to be_valid
      expect(ivan.errors[:base]).to include('A person cannot be their own ancestor.')
    end
  end

  it 'keeps links when soft deleted' do
    Couple.create!(man: ivan, woman: anna)
    petr = FactoryBot.create(:person, father: ivan, mother: anna)
    ivan.update!(deleted_at: Time.current)

    expect(ivan.reload).to be_deleted
    expect(ivan.couples.size).to eq(1)
    expect(petr.reload.father).to eq(ivan)
  end

  describe '.not_deleted' do
    it 'leaves out soft-deleted people' do
      kept = FactoryBot.create(:person)
      FactoryBot.create(:person, deleted_at: Time.current)

      expect(described_class.not_deleted).to eq [kept]
    end
  end

  describe '#record_face!' do
    let(:descriptor) { Array.new(Person::Face::DESCRIPTOR_SIZE, 0.5) }

    before { ivan.avatar.attach(io: Rails.root.join('spec/fixtures/avatar.jpg').open, filename: 'avatar.jpg') }

    it 'saves the fingerprint of the current photo' do
      face = ivan.record_face!(checksum: ivan.avatar_checksum, descriptor:)

      expect(face.reload).to have_attributes(avatar_checksum: ivan.avatar_checksum, descriptor:)
      expect(face).to be_current
    end

    it 'refuses a fingerprint of another photo' do
      expect(ivan.record_face!(checksum: 'old-photo', descriptor:)).to be_nil
      expect(ivan.face).to be_nil
    end
  end

  describe '.full_name_eq' do
    it 'matches the full name in either order, ignoring case and extra spaces' do
      denis = FactoryBot.create(:person, first_name: 'Denis', last_name: 'Postaichuk')

      expect(described_class.full_name_eq('denis postaichuk')).to contain_exactly(denis)
      expect(described_class.full_name_eq(' Postaichuk   Denis ')).to contain_exactly(denis)
    end

    it 'matches a first or last name alone' do
      denis = FactoryBot.create(:person, first_name: 'Denis', last_name: 'Postaichuk')
      david = FactoryBot.create(:person, first_name: 'David', last_name: nil)

      expect(described_class.full_name_eq('Postaichuk')).to contain_exactly(denis)
      expect(described_class.full_name_eq('David')).to contain_exactly(david)
    end

    it 'treats LIKE wildcards as plain characters' do
      FactoryBot.create(:person, first_name: 'David', last_name: nil)

      expect(described_class.full_name_eq('D%')).to be_empty
      expect(described_class.full_name_eq('Davi_')).to be_empty
    end

    it 'matches LIKE wildcards literally' do
      underscored = FactoryBot.create(:person, first_name: 'A_B', last_name: nil)

      expect(described_class.full_name_eq('a_b')).to contain_exactly(underscored)
    end
  end

  it 'drops the face fingerprint with the person' do
    person = FactoryBot.create(:person)
    person.create_face!(avatar_checksum: 'photo', descriptor: nil)

    person.destroy!

    expect(Person::Face.count).to eq 0
  end
end
