# frozen_string_literal: true

module Api
  module PersonAssignment
    private

    def with_person_assignment(attributes, **cleared)
      return attributes unless attributes.key?(:person_id)

      person = Person.not_deleted.find_by!(uuid: attributes.delete(:person_id))
      attributes.merge(person:, **cleared)
    end
  end
end
