# frozen_string_literal: true

# == Schema Information
#
# Table name: person_name_tokens
#
#  id        :integer          not null, primary key
#  field     :string           not null
#  key       :string           not null
#  person_id :integer          not null
#
# Indexes
#
#  index_person_name_tokens_on_key_and_person_id_and_field  (key,person_id,field) UNIQUE
#  index_person_name_tokens_on_person_id                    (person_id)
#
# Foreign Keys
#
#  person_id  (person_id => people.id) ON DELETE => cascade
#
class Person < ApplicationRecord
  class NameToken < ApplicationRecord
    self.table_name = :person_name_tokens

    FIELDS = %w[first_name last_name maiden_name third_name].freeze
    ALIAS_FIELD = 'alias'
    SHARED_FIELDS = %w[first_name last_name].freeze
    APOSTROPHES = /['’‘ʼ`´′]/
    COMBINING_MARKS = /\p{Mn}/
    WORD_SEPARATORS = /[^\p{L}\p{N}]+/
    CYRILLIC = /\p{Cyrillic}/
    CYRILLIC_LOOKALIKES = {
      'A' => 'А', 'B' => 'В', 'C' => 'С', 'E' => 'Е', 'H' => 'Н', 'K' => 'К', 'M' => 'М', 'O' => 'О', 'P' => 'Р',
      'T' => 'Т', 'X' => 'Х', 'a' => 'а', 'c' => 'с', 'e' => 'е', 'o' => 'о', 'p' => 'р', 'x' => 'х', 'y' => 'у',
      'i' => 'і'
    }.freeze
    LATIN_LOOKALIKE = Regexp.union(CYRILLIC_LOOKALIKES.keys)

    attribute :shared, :boolean, default: false
    attribute :shared_field, :string, default: -> { SHARED_FIELDS.first }

    belongs_to :person

    before_validation :normalize_key, if: :manual?

    validates :field, inclusion: { in: [*FIELDS, ALIAS_FIELD] }
    validates :key, presence: true
    validates :key, uniqueness: { scope: %i[person_id field] }, if: :manual?
    validate :key_is_one_word, if: :manual?
    validates :shared_field, inclusion: { in: SHARED_FIELDS }, if: :shared

    scope :manual, -> { where(field: ALIAS_FIELD) }

    def self.keys_for(text)
      text.to_s.unicode_normalize(:nfkc).gsub(COMBINING_MARKS, '').gsub(APOSTROPHES, '')
          .split(WORD_SEPARATORS).compact_blank.map { |word| key_for(word) }
    end

    def self.rows_for(person)
      FIELDS.flat_map { |field| keys_for(person[field]).map { |key| { field:, key: } } }.uniq
    end

    def self.key_for(word)
      word = word.gsub(LATIN_LOOKALIKE, CYRILLIC_LOOKALIKES) if word.match?(CYRILLIC)
      word.downcase(:fold).tr('ё', 'е')
    end
    private_class_method :key_for

    def manual?
      field == ALIAS_FIELD
    end

    private

    def normalize_key
      words = self.class.keys_for(key)
      self.key = words.first if words.one?
    end

    def key_is_one_word
      errors.add(:key, 'must be one word') if key.present? && !self.class.keys_for(key).one?
    end
  end
end
