module Instagram
  class DiscoveryName < ApplicationService
    TRANSLITERATION = {
      'shch' => 'щ', 'sht' => 'щ', 'iia' => 'ия', 'iya' => 'ия', 'zh' => 'ж', 'kh' => 'х', 'ts' => 'ц', 'ch' => 'ч',
      'sh' => 'ш', 'yo' => 'йо', 'yu' => 'ю', 'ya' => 'я', 'ye' => 'е',
      'a' => 'а', 'b' => 'б', 'c' => 'к', 'd' => 'д', 'e' => 'е', 'f' => 'ф', 'g' => 'г', 'h' => 'х', 'i' => 'и',
      'j' => 'й', 'k' => 'к', 'l' => 'л', 'm' => 'м', 'n' => 'н', 'o' => 'о', 'p' => 'п', 'q' => 'к', 'r' => 'р',
      's' => 'с', 't' => 'т', 'u' => 'у', 'v' => 'в', 'w' => 'в', 'x' => 'кс', 'y' => 'й', 'z' => 'з'
    }.freeze
    LATIN_LETTERS = Regexp.union(TRANSLITERATION.keys)
    LATIN_NAME = /\A[a-z]+\z/i
    CYRILLIC = /\p{Cyrillic}/

    def self.call(...) = new.call(...)

    def initialize
      super
      @name_finder = Person::NameFromUsername.new
    end

    def call(username:, display_name:)
      names = profile_names(username, display_name)
      return unless names

      votes = Person::GenderGuess.call(**names).fetch(:signals).values.uniq
      gender = votes.first if votes.one?
      names.merge(first_name: cyrillic_first_name(**names), gender:)
    end

    private

    def profile_names(username, display_name)
      display = @name_finder.call(display_name, require_surname: true)
      return display if display&.fetch(:first_name)

      from_username = @name_finder.call(username, require_surname: true)
      return from_username if !display || from_username&.fetch(:last_name) == display[:last_name]

      display
    end

    def cyrillic_first_name(first_name:, last_name:)
      return first_name unless first_name&.match?(LATIN_NAME) && last_name.match?(CYRILLIC)

      first_name.downcase.gsub(LATIN_LETTERS, TRANSLITERATION).capitalize
    end
  end
end
