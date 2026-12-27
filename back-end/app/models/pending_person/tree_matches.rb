class PendingPerson
  class TreeMatches
    LIMIT = 6
    MAX_EXCLUDED = 12
    PREFIX_LENGTH = 3
    SURNAME_FIELDS = %w[last_name maiden_name].freeze

    def initialize(candidate)
      @first_name = Person::NameToken.keys_for(candidate.first_name)
      @last_name = Person::NameToken.keys_for(candidate.last_name)
      @people = Person.not_deleted
    end

    def find(stage, excluding:)
      matches = case stage
      when 'full_name' then full_name_matches
      when 'similar_name' then full_name_matches(prefix: true)
      when 'surname' then surname_matches
      else @people.none
      end

      matches.where.not(uuid: excluding.first(MAX_EXCLUDED)).with_relatives.includes(avatar_attachment: :blob)
             .order(:last_name, :first_name, :id).limit(LIMIT)
    end

    private

    def full_name_matches(prefix: false)
      return @people.none if @first_name.empty? || @last_name.empty?

      keys = @first_name + @last_name
      keys = keys.map { |key| key.first(PREFIX_LENGTH) } if prefix
      @people.name_search(keys.join(' '), prefix:)
    end

    def surname_matches
      return @people.none if @last_name.empty?

      ids = Person::NameToken.where(field: SURNAME_FIELDS, key: @last_name).group(:person_id)
                            .having('COUNT(DISTINCT key) = ?', @last_name.uniq.size).select(:person_id)
      @people.where(id: ids)
    end
  end
end
