# frozen_string_literal: true

class Person < ApplicationRecord
  # Everyone who carries a family name, was born with it, or is one step away from them.
  # ponytail: works on all living people in memory; fine for a few thousand people.
  class SurnameFamily
    Connection = Struct.new(:person, :relation, :relative)

    attr_reader :stem

    # Families with at least one member, largest first.
    def self.all(people = Person.not_deleted.to_a)
      people.flat_map { |person| Surname.stems(person).map { |stem| [stem, person] } }
            .group_by(&:first)
            .map { |stem, pairs| new(stem, pairs.map(&:last)) }
            .sort_by { |family| [-family.members.size, family.stem] }
    end

    def initialize(stem, members = nil)
      @stem = Surname.stem(stem)
      @members = members
    end

    def members
      @members ||= Person.not_deleted.to_a.select { |person| Surname.stems(person).include?(stem) }
    end

    # The spellings used in the tree, such as Громов and Громова.
    def variants
      members.flat_map { |person| [person.last_name, person.maiden_name] }.compact_blank
             .select { |name| Surname.stem(name) == stem }.tally.sort_by { |name, count| [-count, name] }.map(&:first)
    end

    def bearers
      members.select { |person| Surname.stem(person.last_name) == stem }
    end

    # Women who married into another name; the name is their maiden name only.
    def born_with
      members.reject { |person| Surname.stem(person.last_name) == stem }
    end

    def missing_parents
      members.select { |person| person.father_id.nil? || person.mother_id.nil? }
    end

    def pending_suggestions
      RelativeSuggestion.pending.where(person_id: members.map(&:id))
    end

    # Partners, parents and children of members who do not carry the name themselves.
    def connections
      ids = members.to_set(&:id)
      by_id = members.index_by(&:id)
      links = partner_links(ids) + parent_links(ids) + child_links(ids)
      outsiders = Person.not_deleted.where(id: links.map(&:first)).index_by(&:id)
      links.filter_map do |outsider_id, relation, member_id|
        next unless outsiders.key?(outsider_id)

        Connection.new(outsiders[outsider_id], relation, by_id[member_id])
      end
    end

    private

    def partner_links(ids)
      pairs = Couple.where(man_id: ids.to_a).or(Couple.where(woman_id: ids.to_a)).pluck(:man_id, :woman_id)
      outside_links(pairs.flat_map { |pair| [pair, pair.reverse] }, 'partner', ids)
    end

    def parent_links(ids)
      pairs = members.flat_map { |member| [[member.father_id, member.id], [member.mother_id, member.id]] }
      outside_links(pairs, 'parent', ids)
    end

    def child_links(ids)
      children = Person.where(father_id: ids.to_a).or(Person.where(mother_id: ids.to_a)).where.not(id: ids.to_a)
      pairs = children.pluck(:id, :father_id, :mother_id)
                      .flat_map { |id, father_id, mother_id| [[id, father_id], [id, mother_id]] }
      outside_links(pairs, 'child', ids)
    end

    # [outsider, relation, member] for each [outsider, member] pair that crosses the family's edge.
    def outside_links(pairs, relation, ids)
      pairs.select { |outsider_id, member_id| outsider_id && ids.exclude?(outsider_id) && ids.include?(member_id) }
           .map { |outsider_id, member_id| [outsider_id, relation, member_id] }
    end
  end
end
