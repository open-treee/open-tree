# frozen_string_literal: true

module TextSearchable
  extend ActiveSupport::Concern

  included do
    scope :search, lambda { |query|
      title, description = %w[title description].map { |column| "coalesce(#{table_name}.#{column}, '')" }
      text = "replace(unicode_lower(#{title} || ' ' || #{description}), 'ё', 'е')"

      query.downcase.tr('ё', 'е').split.reduce(all) { |found, word| found.where("instr(#{text}, ?) > 0", word) }
    }
  end
end
