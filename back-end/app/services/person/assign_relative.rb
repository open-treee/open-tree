# frozen_string_literal: true

class Person < ApplicationRecord
  class AssignRelative < ApplicationService
    Error = Class.new(StandardError)

    RELATIVE_GENDERS = { 'father' => 'male', 'mother' => 'female', 'brother' => 'male', 'sister' => 'female',
                         'husband' => 'male', 'wife' => 'female' }.freeze
    RELATIONSHIPS = [*RELATIVE_GENDERS.keys, 'parents'].freeze

    def initialize(person:, relationship:, relative_uuid:)
      super()
      @person = person
      @relationship = relationship.to_s
      @relative_uuid = relative_uuid
    end

    def call
      raise Error, 'Unknown relationship.' unless RELATIONSHIPS.include?(@relationship)

      Person.transaction { assign }
      @person
    end

    private

    def assign
      case @relationship
      when 'parents' then assign_parents
      when 'father', 'mother' then assign_parent
      when 'brother', 'sister' then assign_sibling
      else assign_partner
      end
    end

    def relative
      @relative ||= Person.not_deleted.find_by!(uuid: @relative_uuid).tap do |relative|
        raise Error, 'A person cannot be their own relative.' if relative == @person
        if relative.gender && relative.gender != RELATIVE_GENDERS[@relationship]
          raise Error, "#{relative.display_name} cannot be a #{@relationship}."
        end
      end
    end

    def assign_parents
      couple = Couple.find_by!(uuid: @relative_uuid)
      raise Error, "#{@person.display_name} already has parents." if [@person.father, @person.mother].any?(&:present?)

      @person.update!(father: couple.man, mother: couple.woman)
    end

    def assign_parent
      parent = @person.public_send(@relationship)
      return if parent == relative
      if parent && !parent.deleted?
        raise Error, "#{@person.display_name} already has a #{@relationship}: #{parent.display_name}."
      end

      @person.update!(@relationship => relative)
    end

    def assign_sibling
      known, unknown = [@person, relative].partition { |member| parents_of(member).values.any? }
      raise Error, 'Add the parents of one of them first.' if known.empty?
      return unknown.first.update!(parents_of(known.first)) if unknown.any?
      raise Error, "#{relative.display_name} already has other parents." unless siblings?
    end

    def parents_of(member) = { father_id: member.father_id, mother_id: member.mother_id }

    def siblings? = parents_of(@person) == parents_of(relative)

    def assign_partner
      man, woman = @relationship == 'wife' ? [@person, relative] : [relative, @person]
      return if Couple.exists?(man_id: [man.id, woman.id], woman_id: [man.id, woman.id])

      Couple.pair!(@person, relative, { man:, woman: })
    end
  end
end
