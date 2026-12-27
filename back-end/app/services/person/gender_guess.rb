# frozen_string_literal: true

class Person < ApplicationRecord
  class GenderGuess < ApplicationService
    MALE = 'male'
    FEMALE = 'female'
    GENDERS = [MALE, FEMALE].freeze
    MIN_AGREEING_SIGNALS = 2
    MIN_NAME_EXAMPLES = 2
    MIN_NAME_SHARE = 0.9
    MIN_PHOTO_PROBABILITY = 0.85
    SURNAME_ENDINGS = {
      FEMALE => /(ова|ева|ёва|ина|ына|ская|цкая|ська|цька|ая|ova|eva|ina|yna|skaya|tskaya|aya)\z/,
      MALE => /(ов|ев|ёв|ин|ын|ский|цкий|ський|цький|ой|ий|ov|ev|in|yn|sky|skiy|skii|tsky|oy|iy)\z/
    }.freeze
    BIO_WORDS = {
      FEMALE => %w[мама мамочка жена дочь дочка бабушка бабуля сестра донька дружина бабуся родилась замужем
                   mom mommy mama mother wife daughter grandma granny sister she her],
      MALE => %w[папа папочка отец муж сын дедушка дед брат тато чоловік дідусь родился женат
                 dad daddy papa father husband son grandpa brother he him]
    }.freeze

    def initialize(first_name:, last_name:, bio: nil, photo_gender: nil, photo_probability: nil)
      super()
      @first_name = first_name.to_s
      @last_name = last_name.to_s
      @bio = bio.to_s
      @photo_gender = photo_gender.to_s
      @photo_probability = photo_probability.to_f
    end

    def call
      votes = signals.compact
      gender = GENDERS.find do |candidate|
        votes.values.count(candidate) >= MIN_AGREEING_SIGNALS && votes.values.all?(candidate)
      end
      { gender:, signals: votes }
    end

    private

    def signals
      { first_name: first_name_gender, last_name: last_name_gender, photo: photo_gender, bio: bio_gender }
    end

    def first_name_gender
      key = NameToken.keys_for(@first_name).first
      return if key.nil? || key == UNKNOWN_FIRST_NAME.downcase

      tree_name_gender(key)
    end

    def tree_name_gender(key)
      counts = Person.joins(:name_tokens).where(person_name_tokens: { field: 'first_name', key: }, gender: GENDERS)
                     .group(:gender).count
      leader, count = counts.max_by(&:last)
      total = counts.values.sum
      leader if total >= MIN_NAME_EXAMPLES && count >= total * MIN_NAME_SHARE
    end

    def last_name_gender
      surname = NameToken.keys_for(@last_name).last
      GENDERS.find { |gender| surname&.match?(SURNAME_ENDINGS.fetch(gender)) }
    end

    def photo_gender
      @photo_gender if GENDERS.include?(@photo_gender) && @photo_probability >= MIN_PHOTO_PROBABILITY
    end

    def bio_gender
      words = @bio.downcase.scan(/[[:alpha:]]+/)
      found = GENDERS.select { |gender| words.intersect?(BIO_WORDS.fetch(gender)) }
      found.first if found.one?
    end
  end
end
