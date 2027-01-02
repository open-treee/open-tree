# frozen_string_literal: true

# A godparent of a person: someone already in the tree, or a name when they are not.
# == Schema Information
#
# Table name: godparent_links
#
#  id           :integer          not null, primary key
#  name         :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  godparent_id :integer
#  person_id    :integer          not null
#
# Indexes
#
#  index_godparent_links_on_godparent_id          (godparent_id)
#  index_godparent_links_on_person_and_godparent  (person_id,godparent_id) UNIQUE WHERE godparent_id IS NOT NULL
#  index_godparent_links_on_person_and_name       (person_id,name) UNIQUE WHERE godparent_id IS NULL
#  index_godparent_links_on_person_id             (person_id)
#
# Foreign Keys
#
#  godparent_id  (godparent_id => people.id) ON DELETE => nullify
#  person_id     (person_id => people.id) ON DELETE => cascade
#
class GodparentLink < ApplicationRecord
  belongs_to :person, inverse_of: :godparent_links
  belongs_to :godparent, class_name: 'Person', optional: true, inverse_of: :godchild_links

  include Trackable

  normalizes :name, with: ->(name) { name.to_s.squish.presence }

  before_validation :remember_godparent_name

  validates :godparent_id, uniqueness: {
    scope: :person_id,
    conditions: -> { where.not(godparent_id: nil) }
  }, allow_nil: true
  validates :name, presence: true, unless: :godparent
  validates :name, uniqueness: {
    scope: :person_id,
    conditions: -> { where(godparent_id: nil) }
  }, if: -> { godparent_id.nil? && name.present? }
  validate :people_are_distinct

  def display_name
    godparent&.display_name.presence || name
  end

  def as_api
    { id: godparent&.uuid, name: display_name, deleted: godparent&.deleted? || false }
  end

  private

  def remember_godparent_name
    self.name = godparent.display_name if name.blank? && godparent
  end

  def activity_person_id = person_id

  def activity_name
    "#{display_name} (godparent of #{person.display_name})"
  end

  def people_are_distinct
    errors.add(:godparent, 'cannot be the same person.') if godparent_id && godparent_id == person_id
  end
end
