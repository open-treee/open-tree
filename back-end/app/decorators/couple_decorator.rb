# frozen_string_literal: true

class CoupleDecorator < ApplicationDecorator
  # A couple card: each person with person_id, the Person behind the card (the same person can sit
  # in several couples), and <role>_parent_id, the couple of that person's parents.
  def tree_attributes(parent)
    attributes = parent_attributes(parent).merge(relationship_attributes)
    attributes.merge!(%i[man woman].index_with { |role| person_attributes(role) }.compact)
    assign_native_flag(attributes, parent)
    attributes
  end

  def summary
    { id: model.uuid, name: model.display_name, people: }
  end

  private

  def people
    [model.man, model.woman].compact.reject(&:deleted?).map do |person|
      { name: person.display_name, avatar_url: person.decorate.avatar_url,
        **person.slice(:maiden_name, :birth_date, :end_date, :deceased).symbolize_keys }
    end
  end

  def person_attributes(role)
    person = model.public_send(role)
    return unless person
    return { deleted: true, person_id: person.uuid } if person.deleted?
    return if person.first_name.blank? && person.last_name.blank?

    fields = %i[first_name last_name third_name gender birth_date birth_place end_date deceased adopted city phone
                instagram_urls facebook_urls odnoklassniki_urls telegram_url baptism_date baptism_place
                created_by_id edited_by_id]
    attributes = person.slice(*fields, *(:maiden_name if role == :woman)).symbolize_keys
    attributes.merge!(avatar_url: person.decorate.avatar_url, person_id: person.uuid,
                      godparents: person.godparents_for_api)
    ancestors = possible_ancestors(person)
    attributes[:possible_ancestors] = ancestors if ancestors.any?
    attributes
  end

  def possible_ancestors(person)
    person.possible_ancestors.not_deleted.with_attached_avatar.order(:id).map do |ancestor|
      { id: ancestor.uuid, name: ancestor.display_name, avatar_url: ancestor.decorate.avatar_url }
    end
  end

  def parent_attributes(parent)
    parents = %i[man woman].index_with { |role| model.parent_couple(role) }
    attributes = {
      man_parent_id: parents[:man]&.uuid,
      woman_parent_id: parents[:woman]&.uuid,
      dual_parent: parents.values.all?
    }
    attributes[:active_parent_id] = parent.uuid if parent
    attributes
  end

  def relationship_attributes
    model.slice(:start_date, :end_date, :man_position, :woman_position).symbolize_keys
  end

  # The person who is the parent couple's child is the native one.
  def assign_native_flag(attributes, parent)
    return unless parent

    role = %i[man woman].find do |each|
      person = model.public_send(each)
      person && [person.father_id, person.mother_id] == [parent.man_id, parent.woman_id]
    end
    attributes[role][:native] = true if role && attributes[role]
  end
end
