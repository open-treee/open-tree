# frozen_string_literal: true

class Person < ApplicationRecord
  # One key for the male and female forms of a family name, so Громов, Громова and Gromova meet.
  module Surname
    FEMALE_ENDINGS = {
      'ская' => 'ский', 'цкая' => 'цкий', 'ська' => 'ський', 'цька' => 'цький',
      'ова' => 'ов', 'ева' => 'ев', 'ина' => 'ин', 'ына' => 'ын',
      'ova' => 'ov', 'eva' => 'ev', 'ina' => 'in'
    }.freeze
    FEMALE_ENDING = /(#{Regexp.union(FEMALE_ENDINGS.keys).source})\z/
    YEAR = /\b(\d{4})\b/

    module_function

    def stem(name)
      NameToken.keys_for(name).map { |word| word.sub(FEMALE_ENDING, FEMALE_ENDINGS) }.join(' ').presence
    end

    # The family name a person was born with: a married woman keeps hers as the maiden name.
    def birth_stem(person)
      stem(person.maiden_name) || stem(person.last_name)
    end

    def stems(person)
      [stem(person.last_name), stem(person.maiden_name)].compact.uniq
    end

    def birth_year(person)
      person.birth_date.to_s[YEAR, 1]&.to_i
    end
  end
end
