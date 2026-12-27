# frozen_string_literal: true

module MergeChoices
  extend ActiveSupport::Concern

  SIDES = %w[a b].freeze

  included do
    validate :choices_are_known
  end

  def choice(field)
    value_a, value_b = merge_values(field)
    choices[field] || (value_a.blank? && value_b.present? ? 'b' : 'a')
  end

  def chosen_value(field)
    merge_values(field)[SIDES.index(choice(field))]
  end

  def differs?(field)
    value_a, value_b = merge_values(field)
    value_a != value_b
  end

  private

  def choices_are_known
    unknown = choices.reject { |field, side| self.class::MERGE_FIELDS.include?(field) && SIDES.include?(side) }
    errors.add(:choices, "has unknown entries: #{unknown.keys.join(', ')}") if unknown.any?
  end
end
