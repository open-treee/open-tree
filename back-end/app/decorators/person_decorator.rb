# frozen_string_literal: true

class PersonDecorator < ApplicationDecorator
  def attributes
    {
      id: model.uuid,
      **model.slice(:first_name, :last_name, :third_name, :maiden_name, :gender, :birth_date, :birth_place, :end_date,
                    :deceased, :adopted, :city, :phone, :instagram_urls, :facebook_urls, :odnoklassniki_urls,
                    :telegram_url, :baptism_date, :baptism_place, :created_by_id, :edited_by_id).symbolize_keys,
      godparents: model.godparents_for_api,
      deleted: model.deleted?,
      father_id: model.father&.uuid,
      mother_id: model.mother&.uuid,
      avatar_url:
    }
  end

  def chrome_extension_attributes
    { name: model.display_name, uuid: model.uuid, first_name: model.first_name, last_name: model.last_name }
  end

  def search_attributes
    attributes.merge(relatives:)
  end

  def summary
    { id: model.uuid, name: model.display_name, avatar_url:,
      **model.slice(:gender, :birth_date, :end_date, :deceased).symbolize_keys }
  end

  # The person's couples in their own order, each with the partner (nil when unknown).
  def couple_summaries
    model.couples.map do |couple|
      { id: couple.uuid, start_date: couple.start_date, end_date: couple.end_date,
        position: couple.position_for(model), partner: couple.partner_of(model)&.decorate&.attributes }
    end
  end

  # The photo and its face fingerprint, for face matching; descriptor only while it still fits the photo.
  def face_attributes
    indexed = model.face&.current? || false
    { name: model.display_name, avatar_url:, avatar_checksum: model.avatar_checksum, indexed:,
      descriptor: (model.face.descriptor if indexed) }
  end

  def avatar_url
    h.rails_blob_url(model.avatar, host: h.request.base_url) if model.avatar.attached?
  end

  # The person's descendants, one group of children per couple (in the person's couple order),
  # then children with no couple behind them (one known parent, or parents who are not a couple).
  # The same person can appear more than once, so `key` (the path from the root) tells cards apart
  # while `person.id` always names the one Person.
  # ponytail: a few queries per node; preload when trees get big enough to notice.
  def tree(key = model.uuid, path = Set.new)
    path += [model.id]
    couples = model.couples
    grouped = couples.flat_map { |couple| couple.common_children.to_a }
    {
      key:,
      person: attributes,
      couples: couples.map { |couple| couple_tree(couple, key, path) },
      children: subtrees(own_children - grouped, key, path)
    }
  end

  private

  def couple_tree(couple, key, path)
    partner = couple.partner_of(model)
    key = "#{key}/#{couple.uuid}"
    {
      key:,
      couple_id: couple.uuid,
      start_date: couple.start_date,
      end_date: couple.end_date,
      partner: partner&.decorate&.attributes,
      children: subtrees(couple.common_children.order(:id).to_a, key, path)
    }
  end

  def own_children
    Person.where(father_id: model.id).or(Person.where(mother_id: model.id)).order(:id).to_a
  end

  def relatives
    {
      father: relative(model.father),
      mother: relative(model.mother),
      spouses: model.partners.map { |partner| relative(partner) },
      children: model.children.map { |child| relative(child) }
    }
  end

  def relative(person) = person&.decorate&.summary

  # Skips anyone already on the path, so bad data can never loop.
  def subtrees(children, key, path)
    children.reject { |child| path.include?(child.id) }
            .map { |child| child.decorate.tree("#{key}/#{child.uuid}", path) }
  end
end
