# frozen_string_literal: true

class Person < ApplicationRecord
  class NameFromUsername < ApplicationService
    ROLES = { 'first_name' => :first_name, 'last_name' => :last_name, 'maiden_name' => :last_name }.freeze
    LATIN = {
      'ия' => %w[iya ia iia ija], 'ія' => %w[iia ia iya], 'ья' => %w[ya ia ja], 'ая' => %w[aya aia aja],
      'ий' => %w[iy ii y i ij yi], 'ій' => %w[ii iy i ij], 'ый' => %w[yi y iy], 'кс' => %w[ks x], 'дж' => %w[dzh j dj],
      'а' => %w[a], 'б' => %w[b], 'в' => %w[v], 'г' => %w[g h], 'ґ' => %w[g], 'д' => %w[d], 'е' => %w[e],
      'є' => %w[ye ie e], 'ж' => %w[zh j z], 'з' => %w[z], 'и' => %w[i y], 'і' => %w[i], 'ї' => %w[yi i],
      'й' => %w[y i j], 'к' => %w[k c], 'ьо' => %w[o yo io],
      'л' => %w[l], 'м' => %w[m], 'н' => %w[n], 'о' => %w[o], 'п' => %w[p], 'р' => %w[r], 'с' => %w[s], 'т' => %w[t],
      'у' => %w[u y], 'ф' => %w[f ph], 'х' => %w[kh h x], 'ц' => %w[ts c tz], 'ч' => %w[ch], 'ш' => %w[sh],
      'щ' => %w[shch sch sht], 'ъ' => ['', 'a', 'u'], 'ы' => %w[y i], 'ь' => [''], 'э' => %w[e], 'ю' => %w[yu iu ju u],
      'я' => %w[ya ia ja]
    }.freeze
    LETTERS = Regexp.union(LATIN.keys.sort_by { |letters| -letters.length })
    CYRILLIC = /\p{Cyrillic}/
    LATIN_WORD = /[a-z]+/
    INITIAL_E = 'е'
    INITIAL_YE = 'y'
    MAX_SPELLINGS = 256
    MIN_WORD_LENGTH = 3
    LATIN_NAME = /\A[a-z]{#{MIN_WORD_LENGTH},}\z/
    MIN_PARTIAL_LENGTH = 4
    MIN_UNKNOWN_SURNAME_LENGTH = 5

    def self.latin(word) = word.to_s.downcase.scan(LETTERS).map { |letters| LATIN.fetch(letters).first }.join

    def initialize(username = nil)
      super()
      @username = username
    end

    def call(value = @username, require_surname: false)
      known, unknown = words(value).partition { |word| lexicon.key?(word) }
      first, last = roles(known, require_surname:)
      return unless first || last

      spare = spare_name(unknown, minimum_length: require_surname ? MIN_WORD_LENGTH : MIN_PARTIAL_LENGTH)
      { first_name: name(first, :first_name) || spare, last_name: name(last, :last_name) || spare }
    end

    private

    def words(value)
      NameToken.keys_for(value).flat_map do |word|
        next [word] if lexicon.key?(word) || word.match?(CYRILLIC)

        word.scan(LATIN_WORD).flat_map { |chunk| cover(chunk) || partial(chunk) || [chunk] }
      end.uniq
    end

    def spare_name(unknown, minimum_length:)
      names = unknown.select { |word| word.length >= minimum_length }
      names.first.capitalize if names.one?
    end

    def lexicon
      @lexicon ||= name_counts.sort_by(&:last).each_with_object({}) do |((role, key), count), words|
        [key, *spellings(key)].uniq.each { |spelling| (words[spelling] ||= {})[role] = [key.capitalize, count] }
      end
    end

    def name_counts
      counts = NameToken.where(field: ROLES.keys).where.not(key: UNKNOWN_FIRST_NAME.downcase).group(:field, :key).count
      counts.each_with_object(Hash.new(0)) { |((field, key), count), names| names[[ROLES.fetch(field), key]] += count }
    end

    def spellings(key)
      return [key].grep(LATIN_NAME) unless key.match?(CYRILLIC)

      letters = key.scan(LETTERS)
      return [] unless letters.join == key

      spelled = transliterations(letters)
      spelled += spelled.map { |latin| INITIAL_YE + latin } if key.start_with?(INITIAL_E)
      (spelled + spelled.map(&:squeeze)).uniq.select { |latin| latin.length >= MIN_WORD_LENGTH }
    end

    def transliterations(letters)
      letters.reduce(['']) do |starts, cyrillic|
        starts.product(LATIN.fetch(cyrillic)).map(&:join).first(MAX_SPELLINGS)
      end
    end

    def cover(chunk)
      covers = { 0 => [] }
      (1..chunk.length).each do |finish|
        covers[finish] = (0...finish).filter_map do |start|
          covers[start] + [chunk[start...finish]] if covers[start] && lexicon.key?(chunk[start...finish])
        end.min_by(&:size)
      end
      covers[chunk.length]
    end

    def partial(chunk)
      splits = (1...chunk.length).flat_map do |size|
        words = [chunk[0, size], chunk[size..]]
        [[words, *words], [words, *words.reverse]].select { |_, known, rest| splits?(known, rest) }
      end
      splits.max_by { |_, known, rest| [rest.length.clamp(MIN_WORD_LENGTH, MIN_PARTIAL_LENGTH), known.length] }&.first
    end

    def splits?(known, rest)
      return false unless known.length >= MIN_PARTIAL_LENGTH && lexicon.key?(known)

      count(known, :last_name) >= count(known, :first_name) || rest.length >= MIN_UNKNOWN_SURNAME_LENGTH
    end

    def roles(known, require_surname:)
      candidates = [nil, *known]
      options = candidates.product(require_surname ? known : candidates).select do |first, last|
        first != last && role?(first, :first_name) && role?(last, :last_name)
      end
      options.max_by { |first, last| count(first, :first_name) + count(last, :last_name) }
    end

    def role?(word, role) = word.nil? || lexicon[word].key?(role)

    def count(word, role) = word ? lexicon[word][role]&.last.to_i : 0

    def name(word, role) = word && lexicon[word][role].first
  end
end
