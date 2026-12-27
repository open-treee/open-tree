# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: person_name_tokens
#
#  id        :integer          not null, primary key
#  field     :string           not null
#  key       :string           not null
#  person_id :integer          not null
#
# Indexes
#
#  index_person_name_tokens_on_key_and_person_id_and_field  (key,person_id,field) UNIQUE
#  index_person_name_tokens_on_person_id                    (person_id)
#
# Foreign Keys
#
#  person_id  (person_id => people.id) ON DELETE => cascade
#
RSpec.describe Person::NameToken do
  describe '.keys_for' do
    it 'splits a name into lower-case words' do
      expect(described_class.keys_for(' Анна-Мария  Иванова-Петрова (Пресвитер)'))
        .to eq(%w[анна мария иванова петрова пресвитер])
    end

    it 'treats ё as е and drops stress marks' do
      expect(described_class.keys_for("Фёдор Алекса\u0301ндр")).to eq(%w[федор александр])
    end

    it 'keeps the letters й and ё typed as a letter and a mark' do
      expect(described_class.keys_for("Андреи\u0306 Фе\u0308дор")).to eq(%w[андрей федор])
    end

    it 'keeps a word whole around any kind of apostrophe' do
      expect(described_class.keys_for("Мар'яна Мар’яна Марʼяна")).to eq(%w[маряна маряна маряна])
    end

    it 'reads Latin look-alike letters in a Cyrillic word as Cyrillic' do
      expect(described_class.keys_for('Cаша Anna')).to eq(%w[саша anna])
    end

    it 'finds no words in a blank name' do
      expect(described_class.keys_for(nil)).to eq([])
      expect(described_class.keys_for(' - ')).to eq([])
    end
  end

  describe 'the index of a person' do
    it 'covers every name field and follows name changes' do
      person = FactoryBot.create(:person, first_name: 'Анна', last_name: 'Иванова', maiden_name: 'Петрова',
                                          third_name: 'Ивановна')

      expect(person.name_tokens.pluck(:field, :key)).to contain_exactly(
        %w[first_name анна], %w[last_name иванова], %w[maiden_name петрова], %w[third_name ивановна]
      )

      person.update!(last_name: 'Сидорова', maiden_name: nil)

      expect(person.name_tokens.pluck(:field, :key)).to contain_exactly(
        %w[first_name анна], %w[last_name сидорова], %w[third_name ивановна]
      )
    end

    it 'keeps added words when a name changes' do
      person = FactoryBot.create(:person, first_name: 'Олександр')
      person.name_tokens.manual.create!(key: 'Саша')

      person.update!(first_name: 'Александр')

      expect(person.name_tokens.pluck(:field, :key)).to contain_exactly(%w[first_name александр], %w[alias саша])
    end

    it 'goes away with the person' do
      FactoryBot.create(:person, first_name: 'Анна').destroy!

      expect(described_class.count).to eq(0)
    end
  end
end
