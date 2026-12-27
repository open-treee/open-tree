# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: relative_suggestions
#
#  id           :integer          not null, primary key
#  reasons      :json             not null
#  relation     :string           not null
#  reviewed_at  :datetime
#  score        :integer          not null
#  status       :string           default("pending"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  candidate_id :integer          not null
#  person_id    :integer          not null
#
# Indexes
#
#  idx_on_person_id_candidate_id_relation_0363fcf385  (person_id,candidate_id,relation) UNIQUE
#  index_relative_suggestions_on_candidate_id         (candidate_id)
#  index_relative_suggestions_on_status               (status)
#
# Foreign Keys
#
#  candidate_id  (candidate_id => people.id) ON DELETE => cascade
#  person_id     (person_id => people.id) ON DELETE => cascade
#
RSpec.describe RelativeSuggestion do
  let!(:father) do
    FactoryBot.create(:person, first_name: 'Иван', last_name: 'Громов', gender: 'male', birth_date: '1950')
  end
  let!(:child) do
    FactoryBot.create(:person, first_name: 'Пётр', last_name: 'Громов', third_name: 'Иванович', gender: 'male',
                               birth_date: '1978')
  end

  def suggest(surname: nil)
    finder = RelativeSuggestion::Finder.new(surname:)
    described_class.replace_pending!(finder.people.map(&:id), finder.people.flat_map do |person|
      finder.suggestions_for(person)
    end)
  end

  it 'suggests a father from the family name, patronymic and age, and fills him in when accepted' do
    suggest
    suggestion = described_class.pending.find_by!(person: child, relation: 'father')

    expect(suggestion).to have_attributes(candidate: father, score: 90)
    expect(suggestion.reasons).to include('Patronymic Иванович matches Иван', 'Born 28 years earlier')

    suggestion.accept!
    expect(child.reload.father).to eq(father)
    expect(suggestion.reload.status).to eq('accepted')
    expect(described_class.pending.where(person: child, relation: %w[father sibling])).to be_empty
  end

  it 'leaves out people who are too young to be a parent and the person’s own descendants' do
    grandson = FactoryBot.create(:person, first_name: 'Иван', last_name: 'Громов', gender: 'male', birth_date: '2000',
                                          father: child)
    suggest

    expect(described_class.where(person: child, relation: 'father').pluck(:candidate_id)).not_to include(grandson.id)
  end

  it 'suggests the partner of a known parent as the other parent' do
    child.update!(father:)
    mother = FactoryBot.create(:person, first_name: 'Мария', last_name: 'Петрова', gender: 'female')
    Couple.create!(man: father, woman: mother)
    suggest

    expect(described_class.pending.find_by!(person: child,
                                            relation: 'mother')).to have_attributes(
                                              candidate: mother, score: 50
                                            )
  end

  it 'suggests a sibling with known parents and copies those parents when accepted' do
    mother = FactoryBot.create(:person, first_name: 'Мария', last_name: 'Громова', gender: 'female')
    sister = FactoryBot.create(:person, first_name: 'Анна', last_name: 'Петрова', maiden_name: 'Громова',
                                        third_name: 'Иванович', birth_date: '1980', father:, mother:)
    suggest(surname: 'Громова')

    suggestion = described_class.pending.find_by!(person: child, relation: 'sibling')
    expect(suggestion.candidate).to eq(sister)
    suggestion.accept!
    expect(child.reload).to have_attributes(father:, mother:)
  end

  it 'never suggests a rejected pair again' do
    suggest
    described_class.pending.find_by!(person: child, relation: 'father').reject!
    suggest

    expect(described_class.where(person: child, candidate: father,
                                 relation: 'father').pluck(:status)).to eq(['rejected'])
  end

  it 'refuses to replace a parent who is already known' do
    suggest
    suggestion = described_class.pending.find_by!(person: child, relation: 'father')
    child.update!(father: FactoryBot.create(:person, gender: 'male'))

    expect { suggestion.accept! }.to raise_error(described_class::InvalidSuggestion, /already has a father/)
    expect(suggestion.reload).to be_pending
  end
end
