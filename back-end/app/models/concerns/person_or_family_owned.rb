# frozen_string_literal: true

module PersonOrFamilyOwned
  extend ActiveSupport::Concern

  PERSON_INCLUDES = { avatar_attachment: :blob }.freeze
  OWNER_INCLUDES = { person: PERSON_INCLUDES, couple: { man: PERSON_INCLUDES, woman: PERSON_INCLUDES } }.freeze

  included do
    with_options optional: true, inverse_of: model_name.plural.to_sym do
      belongs_to :person
      belongs_to :couple
    end

    scope :newest_first, -> { order(id: :desc) }
    scope :with_owner, -> { includes(OWNER_INCLUDES) }
    scope :of_person_and_families, ->(person) { where(person:).or(where(couple: person.couples)) }

    validate :belongs_to_one_owner
  end

  def owner_person_id = person_id || couple&.man_id || couple&.woman_id

  private

  def activity_person_id = owner_person_id

  def belongs_to_one_owner
    errors.add(:base, 'Choose either a person or a family.') if person_id && couple_id
  end
end
