# frozen_string_literal: true

# Looks again for possible parents and siblings, for everyone or for one family name.
class RecomputeRelativeSuggestionsJob < ApplicationJob
  queue_as :default

  BATCH_SIZE = 100

  def perform(surname = nil)
    finder = RelativeSuggestion::Finder.new(surname:)
    people = finder.people
    log_activity("Checking #{people.size} people with a missing parent#{" named #{surname}" if surname.present?}.")

    suggestions = find_suggestions(finder, people)
    saved = RelativeSuggestion.replace_pending!(people.map(&:id), suggestions)
    log_activity("Saved #{saved} #{'suggestion'.pluralize(saved)} to review#{summary(suggestions)}.")
  end

  private

  def find_suggestions(finder, people)
    people.each_slice(BATCH_SIZE).with_index(1).flat_map do |batch, number|
      suggestions = batch.flat_map { |person| finder.suggestions_for(person) }
      log_activity("Checked #{[number * BATCH_SIZE, people.size].min} of #{people.size} people.")
      suggestions
    end
  end

  def summary(suggestions)
    counts = suggestions.map(&:relation).tally
    " (#{counts.map { |relation, count| "#{count} #{relation}" }.join(', ')})" if counts.any?
  end
end
