# frozen_string_literal: true

class RelativeSuggestion
  # Guesses missing parents and siblings from family names, patronymics, birth years, cities and
  # the partners of a parent who is already known.
  # ponytail: loads every living person into memory; fine for a few thousand people.
  class Finder
    MIN_SCORE = 50
    PER_RELATION = 5
    PARENT_AGE = { 'father' => 16..65, 'mother' => 15..50 }.freeze
    SIBLING_AGE_GAP = 20
    SCORES = { surname: 30, partner: 50, patronymic: 40, same_patronymic: 30, age: 20, city: 10 }.freeze

    Suggestion = Struct.new(:person, :candidate, :relation, :score, :reasons) do
      def attributes
        { person_id: person.id, candidate_id: candidate.id, relation:, score:, reasons: }
      end
    end

    def initialize(surname: nil)
      @surname = Person::Surname.stem(surname)
      @people = Person.not_deleted.to_a
      @by_id = @people.index_by(&:id)
      @by_last_name = @people.group_by { |person| Person::Surname.stem(person.last_name) }
      @by_birth_name = @people.group_by { |person| Person::Surname.birth_stem(person) }
      @children = links(@people.flat_map { |person| [[person.father_id, person.id], [person.mother_id, person.id]] })
      @partners = links(Couple.where.not(man_id: nil).where.not(woman_id: nil).pluck(:man_id, :woman_id)
                              .flat_map { |pair| [pair, pair.reverse] })
    end

    # People this run looks at: everyone missing a parent, or only those of one family name.
    def people
      @people.select do |person|
        (person.father_id.nil? || person.mother_id.nil?) &&
          (@surname.nil? || Person::Surname.stems(person).include?(@surname))
      end
    end

    def suggestions_for(person)
      excluded = descendant_ids(person).merge(@partners[person.id]) << person.id
      RELATIONS.flat_map do |relation|
        candidates(person, relation).uniq.reject { |candidate| excluded.include?(candidate.id) }
                                    .filter_map { |candidate| suggestion(person, candidate, relation) }
                                    .select { |suggestion| suggestion.score >= MIN_SCORE }
                                    .max_by(PER_RELATION, &:score)
      end
    end

    private

    def candidates(person, relation)
      return [] if relation == 'father' && person.father_id
      return [] if relation == 'mother' && person.mother_id
      return [] if relation == 'sibling' && (person.father_id || person.mother_id)

      send(:"#{relation}_candidates", person, Person::Surname.birth_stem(person))
    end

    # Men keep their family name, so a father carries the person's birth name.
    def father_candidates(person, birth_name)
      Array(@by_last_name[birth_name]).select { |candidate| male?(candidate) } + partners_of(person.mother_id)
    end

    # A mother usually took the father's name when she married.
    def mother_candidates(person, birth_name)
      Array(@by_last_name[birth_name]).reject { |candidate| male?(candidate) } + partners_of(person.father_id)
    end

    # Accepting a sibling copies that sibling's parents, so only people with a known parent count.
    def sibling_candidates(_person, birth_name)
      Array(@by_birth_name[birth_name]).select { |candidate| candidate.father_id || candidate.mother_id }
    end

    def suggestion(person, candidate, relation)
      age = age_reason(person, candidate, relation)
      return if age == false

      reasons = { surname: surname_reason(person, candidate, relation), partner: partner_reason(person, candidate),
                  age:, city: (city_reason(candidate) if candidate.city.present? && candidate.city == person.city) }
      reasons.merge!(patronymic_reason(person, candidate, relation)).compact!
      Suggestion.new(person, candidate, relation, reasons.keys.sum { |key| SCORES.fetch(key) }, reasons.values)
    end

    def surname_reason(person, candidate, relation)
      name = relation == 'sibling' ? Person::Surname.birth_stem(candidate) : Person::Surname.stem(candidate.last_name)
      "Same family name #{candidate.last_name}" if name && name == Person::Surname.birth_stem(person)
    end

    def partner_reason(person, candidate)
      return unless [person.father_id, person.mother_id].any? { |id| id && @partners[id].include?(candidate.id) }

      "Partner of #{person.display_name}'s known parent"
    end

    def city_reason(candidate)
      "Same city #{candidate.city}"
    end

    def patronymic_reason(person, candidate, relation)
      patronymic = first_key(person.third_name)
      root = name_root(candidate.first_name)
      if relation == 'father' && patronymic && root && patronymic.start_with?(root)
        { patronymic: "Patronymic #{person.third_name} matches #{candidate.first_name}" }
      elsif relation == 'sibling' && patronymic && patronymic == first_key(candidate.third_name)
        { same_patronymic: "Same patronymic #{person.third_name}" }
      else
        {}
      end
    end

    # A reason, nil when a birth year is unknown, or false when the ages rule the candidate out.
    def age_reason(person, candidate, relation)
      person_year = Person::Surname.birth_year(person)
      candidate_year = Person::Surname.birth_year(candidate)
      return unless person_year && candidate_year

      gap = person_year - candidate_year
      if relation == 'sibling'
        gap.abs <= SIBLING_AGE_GAP && "Born #{gap.abs} years apart"
      else
        PARENT_AGE.fetch(relation).cover?(gap) && "Born #{gap} years earlier"
      end
    end

    # Иван gives Иванович and Иванов, Дмитрий gives Дмитриевич.
    def name_root(first_name)
      key = first_key(first_name)
      return if key.nil? || key.length < 3 || key == first_key(Person::UNKNOWN_FIRST_NAME)

      key.first([3, key.length - 2].max)
    end

    def first_key(name)
      Person::NameToken.keys_for(name).first
    end

    # Without a gender, a male form of the family name (Громов, not Громова) decides.
    def male?(person)
      return person.gender == 'male' if person.gender

      Person::Surname.stem(person.last_name) == first_key(person.last_name)
    end

    def partners_of(parent_id)
      parent_id ? @partners[parent_id].filter_map { |id| @by_id[id] } : []
    end

    def links(pairs)
      pairs.each_with_object(Hash.new { |hash, id| hash[id] = [] }) do |(from, to), links|
        links[from] << to if from && to
      end
    end

    def descendant_ids(person)
      ids = Set.new
      queue = @children[person.id].dup
      while (id = queue.shift)
        queue.concat(@children[id]) if ids.add?(id)
      end
      ids
    end
  end
end
