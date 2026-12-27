# frozen_string_literal: true

# == Schema Information
#
# Table name: couples
#
#  id             :integer          not null, primary key
#  end_date       :string
#  man_position   :integer
#  start_date     :string
#  uuid           :string           not null
#  woman_position :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  created_by_id  :bigint
#  edited_by_id   :bigint
#  man_id         :bigint
#  woman_id       :bigint
#
# Indexes
#
#  index_couples_on_man_id_and_woman_id  (man_id,woman_id) UNIQUE
#  index_couples_on_uuid                 (uuid) UNIQUE
#  index_couples_on_woman_id             (woman_id)
#
# Foreign Keys
#
#  created_by_id  (created_by_id => admin_users.id)
#  edited_by_id   (edited_by_id => admin_users.id)
#  man_id         (man_id => people.id) ON DELETE => nullify
#  woman_id       (woman_id => people.id) ON DELETE => nullify
#
class Couple < ApplicationRecord
  PERSON_ROLES = %w[man woman].freeze
  GENDERS = { 'man' => 'male', 'woman' => 'female' }.freeze

  with_options class_name: 'Person', optional: true do
    belongs_to :man, inverse_of: :couples_as_man
    belongs_to :woman, inverse_of: :couples_as_woman
  end
  has_many :documents, dependent: :nullify, inverse_of: :couple
  has_many :document_groups, dependent: :nullify, inverse_of: :couple

  include AdminAuthorship
  include Trackable

  before_create { self.uuid ||= SecureRandom.uuid }

  validates :man_id, uniqueness: { scope: :woman_id }, allow_nil: true
  validate :partners_are_distinct

  scope :name_search, lambda { |query, prefix: false, include_deleted: false|
    Person::NameSearch.new(query, prefix:, include_deleted:).couples(all)
  }
  scope :full_name_eq, ->(value) { name_search(value, include_deleted: true) }

  def self.ransackable_scopes(_auth_object = nil)
    [:full_name_eq]
  end

  # The couple of these parents. A new pair takes over a parent's single couple with no children
  # left, so that parent keeps one card in the tree.
  def self.of_parents!(father_id, mother_id)
    couple = find_by(man_id: father_id, woman_id: mother_id)
    return couple if couple

    singles = childless_singles(father_id, mother_id)
    singles.drop(1).each { |single| singles.first.absorb!(single) }
    singles.first&.tap { |single| single.update!(man_id: father_id, woman_id: mother_id) } ||
      create!(man_id: father_id, woman_id: mother_id)
  end

  def self.pair!(person, partner, attributes)
    couple = childless_single(person)&.tap { |single| single.update!(attributes) } || create!(attributes)
    childless_single(partner)&.then { |single| couple.absorb!(single) }
    couple
  end

  def self.childless_single(person)
    where(man_id: person.id, woman_id: nil).or(where(woman_id: person.id, man_id: nil))
                                           .find { |couple| couple.children.empty? }
  end
  private_class_method :childless_single

  def self.childless_singles(father_id, mother_id)
    return [] unless father_id && mother_id

    where(man_id: father_id, woman_id: nil).or(where(man_id: nil, woman_id: mother_id))
                                           .select { |single| single.children.none? }
  end
  private_class_method :childless_singles

  def absorb!(couple)
    [couple.documents, couple.document_groups].each { |records| records.update_all(couple_id: id) }
    couple.destroy!
  end

  # Everyone whose known parents are exactly this couple's people, so a couple with one person
  # holds the children with one known parent.
  def children
    return Person.none unless man_id || woman_id

    Person.where(father_id: man_id, mother_id: woman_id)
  end

  # Children are defined by their two parents, never by a list on the couple.
  def common_children
    man_id && woman_id ? children : Person.none
  end

  # The children's couples, siblings in order and each child's couples in that child's order.
  # ponytail: a few queries per child; preload when trees get big enough to notice.
  def child_couples
    children.order(:id).flat_map(&:couples).uniq
  end

  # The couple of the parents of the person in this role.
  def parent_couple(role)
    person = public_send(role)
    return unless person&.father_id || person&.mother_id

    Couple.find_by(man_id: person.father_id, woman_id: person.mother_id)
  end

  def root?
    [man, woman].compact.none? { |person| person.father_id || person.mother_id }
  end

  def position_for(person)
    person.id == man_id ? man_position : woman_position
  end

  def partner_of(person)
    person.id == man_id ? woman : man
  end

  def display_name
    names = [man, woman].compact.reject(&:deleted?)
                        .map { |person| [person.first_name, person.last_name].compact_blank.join(' ') }.compact_blank
    return "Family #{id}" if names.empty?
    return "#{names.first} Family" if names.size == 1

    "#{names.first} & #{names.last} Family"
  end

  private

  # The tree makes a couple for every single person too; only a real pair is news for the feed.
  def track_activity? = man_id.present? && woman_id.present?

  def activity_person_id = man_id || woman_id

  def partners_are_distinct
    errors.add(:woman, 'cannot be the same person as the man.') if man_id && man_id == woman_id
  end
end
