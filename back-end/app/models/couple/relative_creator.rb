# frozen_string_literal: true

class Couple
  class RelativeCreator
    RELATIVE_GENDERS = {
      'father' => 'male',
      'mother' => 'female',
      'brother' => 'male',
      'sister' => 'female',
      'son' => 'male',
      'daughter' => 'female',
      'grandson' => 'male',
      'granddaughter' => 'female',
      'male_ancestor' => 'male',
      'female_ancestor' => 'female'
    }.freeze
    PARENT_RELATIONSHIPS = %w[father mother].freeze
    CHILD_RELATIONSHIPS = %w[son daughter].freeze
    GRANDCHILD_RELATIONSHIPS = %w[grandson granddaughter].freeze
    ANCESTOR_RELATIONSHIPS = %w[male_ancestor female_ancestor].freeze

    InvalidRelationship = Class.new(StandardError)
    OccupiedRole = Class.new(StandardError)

    def initialize(couple, person_role:, relationship:, attributes:, relative_uuid: nil)
      @couple = couple
      @person_role = person_role.to_s
      @relationship = relationship.to_s
      @attributes = attributes
      @relative_uuid = relative_uuid
    end

    def create!
      Person.transaction do
        validate!
        case relationship
        when *PARENT_RELATIONSHIPS then create_parent!
        when *ANCESTOR_RELATIONSHIPS, *GRANDCHILD_RELATIONSHIPS then add_indirect_relative!
        when *CHILD_RELATIONSHIPS then create_child!(couple.man_id, couple.woman_id)
        else create_sibling!
        end
      end
    end

    private

    attr_reader :couple, :person_role, :relationship, :attributes, :relative_uuid

    def validate!
      return if Couple::PERSON_ROLES.include?(person_role) && RELATIVE_GENDERS.key?(relationship) && person

      raise InvalidRelationship, 'Invalid relationship.'
    end

    def person
      @person ||= couple.public_send(person_role)
    end

    def add_indirect_relative!
      raise InvalidRelationship, 'The selected person has been deleted.' if person.deleted?

      relative = relative_uuid.present? ? find_existing_relative! : new_relative
      if GRANDCHILD_RELATIONSHIPS.include?(relationship)
        person.grandchild_links.find_or_create_by!(grandchild: relative)
      else
        person.possible_ancestor_links.find_or_create_by!(ancestor: relative)
      end
      relative
    end

    def find_existing_relative!
      raise InvalidRelationship, 'Choose one person.' unless relative_uuid.is_a?(String)

      gender = RELATIVE_GENDERS.fetch(relationship)
      relative = Person.not_deleted.find_by(gender:, uuid: relative_uuid)
      raise InvalidRelationship, 'Choose another person of the selected gender.' if !relative || relative == person

      Couple.create!(Couple::GENDERS.key(gender) => relative) if relative.couples.empty?
      relative
    end

    # The new parent joins the other known parent, if any, in the parents' couple.
    def create_parent!
      raise OccupiedRole, "#{relationship.capitalize} already exists." if present_parent?

      new_relative.tap { |relative| person.update!(relationship => relative) }
    end

    def parents_unknown?
      person.father_id.nil? && person.mother_id.nil?
    end

    # A deleted parent can be replaced.
    def present_parent?
      person.public_send(relationship)&.deleted? == false
    end

    def create_sibling!
      raise InvalidRelationship, 'Add a parent first.' if parents_unknown?

      create_child!(person.father_id, person.mother_id)
    end

    # A child gets a couple of their own, the way every person shows in the tree.
    def create_child!(father_id, mother_id)
      new_relative(father_id:, mother_id:)
    end

    def new_relative(parents = {})
      fields = attributes.to_h.symbolize_keys
                         .slice(:first_name, :last_name, :maiden_name, :birth_date, :end_date, :adopted,
                                :baptism_date, :baptism_place, :godparents)
      fields[:first_name] = fields[:first_name]&.upcase_first
      Person::Create.call(fields.merge(parents, gender: RELATIVE_GENDERS.fetch(relationship)))
    end
  end
end
