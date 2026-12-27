# frozen_string_literal: true

class Person < ApplicationRecord
  class Duplicates
    MIN_NAME_SIMILARITY = 0.88
    NAMESAKE_LIMIT = 6
    NAME_FIELDS = [
      ['first_name', NameToken::ALIAS_FIELD],
      ['last_name', 'maiden_name', NameToken::ALIAS_FIELD]
    ].freeze

    Match = Data.define(:person, :same_birth_date, :shared_relatives)

    def initialize(person)
      @person = person
    end

    def matches
      matches_for(born_the_same_day, same_birth_date: true) +
        matches_for(namesakes, same_birth_date: false).max_by(NAMESAKE_LIMIT) { |match| match.shared_relatives.size }
    end

    private

    def matches_for(people, same_birth_date:)
      Person.with_relatives.with_attached_avatar.where(id: people.map(&:id)).order(:id).map do |other|
        Match.new(person: other, same_birth_date:, shared_relatives: relative_names(@person) & relative_names(other))
      end
    end

    def born_the_same_day
      return [] if @person.birth_date.blank?

      others.where.not(birth_date: [nil, '']).includes(:name_tokens).select do |other|
        PartialDate.same?(@person.birth_date, other.birth_date) && similar_name?(other)
      end
    end

    def namesakes
      return [] if @person.first_name == UNKNOWN_FIRST_NAME || @person.last_name.blank?

      others.name_search(@person.display_name)
            .reject { |other| PartialDate.comparable?(@person.birth_date, other.birth_date) }
    end

    def others
      Person.not_deleted.where.not(id: [@person.id, *@person.parent_ids, *@person.grandparent_ids])
            .where.not(id: @person.descendants)
    end

    def similar_name?(other)
      NAME_FIELDS.all? do |fields|
        spellings(@person, fields).product(spellings(other, fields)).any? do |names|
          DidYouMean::JaroWinkler.distance(*names) >= MIN_NAME_SIMILARITY
        end
      end
    end

    def spellings(person, fields)
      person.name_tokens.select { |token| fields.include?(token.field) }.map do |token|
        stem = Surname.stem(token.key)
        NameFromUsername.latin(stem).presence || stem
      end
    end

    def relative_names(person)
      relatives = [person.father, person.mother, *person.children, *person.partners].compact
      relatives.reject { |relative| relative.first_name == UNKNOWN_FIRST_NAME }.map(&:display_name)
    end
  end
end
