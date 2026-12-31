# frozen_string_literal: true

class Person < ApplicationRecord
  class Merge < Merger
    include ActiveModel::Model
    include MergeChoices

    MERGE_FIELDS = MergeAmbiguousItem::MERGE_FIELDS
    COUPLE_DATES = %w[start_date end_date].freeze

    attr_accessor :person_a, :person_b
    attr_writer :choices

    validate :people_are_not_married, :people_are_not_ancestors

    def choices = @choices ||= {}

    def merge!
      validate!
      Person.transaction do
        align_genders!
        super
      end
    end

    def merge_values(field)
      people.map { |person| field == 'avatar' ? person.avatar.blob : person.public_send(field) }
    end

    def chosen_value(field)
      LINK_LISTS.include?(field.to_sym) ? merge_values(field).flatten.uniq : super
    end

    def create_merged_person!(attributes) = MergedPerson.create!(attributes)

    private

    def people = [person_a, person_b]

    def items = [self]

    def align_genders!
      gender = chosen_value('gender')
      people.each { |person| person.update!(gender:) unless person.gender == gender }
      people.each(&:reload)
    end

    def merge_couples!
      absorb_shared_couples!
      yield
      absorb_childless_singles!
    end

    def absorb_shared_couples!
      kept = person_a.couples.index_by { |couple| [couple.man_id, couple.woman_id] }
      person_b.couples.each do |couple|
        twin = kept[[mapped(couple.man_id), mapped(couple.woman_id)]]
        next unless twin

        dates = COUPLE_DATES.index_with { |field| twin[field].presence || couple[field] }
        twin.absorb!(couple)
        twin.update!(dates)
      end
    end

    def absorb_childless_singles!
      couples = person_a.reload.couples
      singles = couples.select { |couple| couple.partner_of(person_a).nil? && couple.children.none? }
      kept = (couples - singles).first || singles.shift
      singles.each { |single| kept.absorb!(single) }
    end

    def people_are_not_married
      return unless person_a.partners.include?(person_b)

      errors.add(:base, 'They are married to each other, so they are two different people.')
    end

    def people_are_not_ancestors
      return unless person_a.descendants.exists?(person_b.id) || person_b.descendants.exists?(person_a.id)

      errors.add(:base, 'One of them is an ancestor of the other, so they are two different people.')
    end
  end
end
