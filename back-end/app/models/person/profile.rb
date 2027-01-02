# frozen_string_literal: true

class Person < ApplicationRecord
  class Profile
    def initialize(person)
      @person = person
    end

    def to_h
      {
        person: @person.decorate.search_attributes.merge(name: @person.display_name),
        parents: cards([@person.father, @person.mother]),
        marriages:,
        children: cards(children),
        grandchildren:,
        godparents: @person.godparents_for_api,
        godchildren: cards(godchildren),
        duplicates:
      }
    end

    private

    def children
      @children ||= @person.children.reject(&:deleted?)
    end

    def marriages
      @person.couples.filter_map do |couple|
        partner = cards([couple.partner_of(@person)]).first
        partner&.merge(couple_id: couple.uuid, wedding_date: couple.start_date, marriage_end_date: couple.end_date)
      end
    end

    def grandchildren
      (linked_grandchildren + unlinked_grandchildren).map do |grandchild|
        parent = children.find { |child| grandchild.parent_ids.include?(child.id) }
        grandchild.decorate.summary.merge(parent_id: parent&.uuid)
      end
    end

    def linked_grandchildren
      Person.where(father: children).or(Person.where(mother: children)).not_deleted.with_attached_avatar.order(:id)
    end

    def unlinked_grandchildren
      GrandparentLink.unresolved.where(grandparent: @person)
                     .includes(grandchild: { avatar_attachment: :blob }).map(&:grandchild)
    end

    def godchildren
      Person.where(id: @person.godchild_links.select(:person_id)).not_deleted.with_attached_avatar.order(:id)
    end

    def duplicates
      Duplicates.new(@person).matches.map do |match|
        match.person.decorate.search_attributes.merge(
          name: match.person.display_name, same_birth_date: match.same_birth_date,
          shared_relatives: match.shared_relatives
        )
      end
    end

    def cards(people)
      people.compact.reject(&:deleted?).map { |person| person.decorate.summary }
    end
  end
end
