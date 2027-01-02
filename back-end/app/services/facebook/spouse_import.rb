# frozen_string_literal: true

module Facebook
  class SpouseImport
    OPPOSITE_GENDERS = { 'male' => 'female', 'female' => 'male' }.freeze

    def self.call(person, spouse)
      relationship = gender_of(person, spouse) == 'female' ? 'husband' : 'wife'
      Person::AssignRelative.call(person:, relationship:, relative_uuid: spouse.uuid)
    end

    def self.gender_of(person, spouse)
      person.gender || OPPOSITE_GENDERS[spouse.gender] ||
        likely_gender(person) || OPPOSITE_GENDERS[likely_gender(spouse)]
    end

    def self.likely_gender(person)
      guess = Person::GenderGuess.call(first_name: person.first_name, last_name: person.last_name)
      genders = guess[:signals].values.uniq
      genders.first if genders.one?
    end
    private_class_method :gender_of, :likely_gender
  end
end
