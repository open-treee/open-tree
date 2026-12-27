# == Schema Information
#
# Table name: grandparent_links
#
#  id             :integer          not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  grandchild_id  :integer          not null
#  grandparent_id :integer          not null
#
# Indexes
#
#  index_grandparent_links_on_grandchild_id                     (grandchild_id)
#  index_grandparent_links_on_grandparent_id_and_grandchild_id  (grandparent_id,grandchild_id) UNIQUE
#
# Foreign Keys
#
#  grandchild_id   (grandchild_id => people.id) ON DELETE => cascade
#  grandparent_id  (grandparent_id => people.id) ON DELETE => cascade
#
class GrandparentLink < ApplicationRecord
  PARENT_ROLES = { 'female' => :mother, 'male' => :father }.freeze

  belongs_to :grandparent, class_name: 'Person', inverse_of: :grandchild_links
  belongs_to :grandchild, class_name: 'Person', inverse_of: :grandparent_links

  validates :grandchild_id, uniqueness: { scope: :grandparent_id }
  validate :generations_are_distinct, :parent_missing, if: -> { grandparent && grandchild }

  scope :unresolved, lambda {
    active = Person.not_deleted
    where(grandparent: active, grandchild: active)
      .where(<<~SQL.squish)
        NOT EXISTS (
          SELECT * FROM people AS child
          JOIN people AS parent ON parent.id IN (child.father_id, child.mother_id)
          WHERE child.id = grandparent_links.grandchild_id
            AND grandparent_links.grandparent_id IN (parent.father_id, parent.mother_id)
        )
      SQL
  }

  def summary
    { grandparent_id: grandparent.uuid, grandparent_name: grandparent.display_name,
      grandchild_id: grandchild.uuid, grandchild_name: grandchild.display_name }
  end

  def parent_choices
    grandparent.children.reject(&:deleted?).select do |child|
      role = PARENT_ROLES[child.gender]
      role && grandchild.public_send(:"#{role}_id").nil?
    end
  end

  def assign_parent!(uuid)
    with_lock do
      grandchild.lock!
      raise ActiveRecord::RecordNotFound unless self.class.unresolved.exists?(id:)

      parent = find_parent!(uuid)
      grandchild.update!(PARENT_ROLES.fetch(parent.gender) => parent)
    end
  end

  private

  def find_parent!(uuid)
    parent = parent_choices.find { |child| child.uuid == uuid }
    return parent if parent

    errors.add(:base, 'Choose a child of this grandparent for an empty parent slot.')
    raise ActiveRecord::RecordInvalid, self
  end

  def generations_are_distinct
    if grandchild == grandparent || grandchild.descendants.exists?(id: grandparent_id)
      errors.add(:base, 'A person cannot be their own ancestor.')
    elsif grandchild.parent_ids.include?(grandparent_id)
      errors.add(:base, 'This person is already a direct child.')
    end
  end

  def parent_missing
    if grandchild.grandparent_ids.include?(grandparent_id)
      errors.add(:base, 'This grandchild already has a parent in this branch.')
    elsif grandchild.parent_ids.many?
      errors.add(:base, 'Both parents are known. Check their parents instead.')
    end
  end
end
