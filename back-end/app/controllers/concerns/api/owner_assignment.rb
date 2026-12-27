# frozen_string_literal: true

module Api
  module OwnerAssignment
    OWNERS = { person_id: Person, couple_id: Couple }.freeze

    private

    def owned(records)
      return records.of_person_and_families(Person.find_by!(uuid: params[:person_id])) if params.key?(:person_id)
      return records.where(couple: Couple.find_by!(uuid: params[:couple_id])) if params.key?(:couple_id)

      records
    end

    def with_owner_ids(attributes)
      OWNERS.each do |key, owner|
        attributes[key] = owner.find_by!(uuid: attributes[key]).id if attributes[key].present?
      end
      attributes
    end
  end
end
