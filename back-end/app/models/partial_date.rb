# frozen_string_literal: true

module PartialDate
  MONTH_NAMES = [
    %w[jan янв січ], %w[feb фев лют], %w[mar мар бер], %w[apr апр кві], %w[may май мая тра], %w[jun июн чер],
    %w[jul июл лип], %w[aug авг сер], %w[sep сен вер], %w[oct окт жов], %w[nov ноя лис], %w[dec дек гру]
  ].freeze
  FIRST_MONTH = 1
  MONTHS = MONTH_NAMES.each.with_index(FIRST_MONTH)
                      .flat_map { |names, month| names.map { |name| [name, month] } }.to_h.freeze
  MONTH_NAME_LENGTH = 3
  WORD = /\d+|\p{L}+/
  YEAR = /\A\d{4}\z/
  MONTH_OR_DAY = /\A\d{1,2}\z/
  MONTH_OR_DAY_LENGTH = 2

  module_function

  def parse(text)
    words = text.to_s.downcase.scan(WORD)
    year = words.grep(YEAR).first
    numbers = words.grep(MONTH_OR_DAY)
    numbers.reverse! unless words.first == year
    month = month_named_in(words) || numbers.shift
    { year:, month:, day: numbers.first }.compact.transform_values(&:to_i)
  end

  def normalize(text)
    date = parse(text)
    return text.to_s.squish unless date[:year]

    date.values_at(:year, :month, :day).compact.map { |part| part.to_s.rjust(MONTH_OR_DAY_LENGTH, '0') }.join('-')
  end

  def month_named_in(words)
    words.filter_map { |word| MONTHS[word.first(MONTH_NAME_LENGTH)] }.first
  end

  def comparable?(text, other_text)
    parse(text).keys.intersect?(parse(other_text).keys)
  end

  def same?(text, other_text)
    date = parse(text)
    other_date = parse(other_text)
    comparable?(text, other_text) && (date.keys & other_date.keys).all? { |part| date[part] == other_date[part] }
  end
end
