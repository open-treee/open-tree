# frozen_string_literal: true

module TreeHelper
  def person_cell(person)
    return if person.nil?

    year = Person::Surname.birth_year(person)
    safe_join([link_to(person.display_name, person_path(person)), (" (b. #{year})" if year)].compact)
  end

  def surname_link(name)
    stem = Person::Surname.stem(name)
    stem ? link_to(name, surnames_path(name: stem)) : name
  end

  def parents_cell(person)
    missing = [('father' if person.father_id.nil?), ('mother' if person.mother_id.nil?)].compact
    safe_join([person_cell(person.father), person_cell(person.mother),
               (badge("no #{missing.join(', ')}", 'warning') if missing.any?)].compact, ' · ')
  end

  def review_buttons(suggestion)
    return badge(suggestion.status) unless suggestion.pending?

    safe_join([
                button_to('Accept', accept_relative_suggestion_path(suggestion), method: :put,
                                                                                 form: { style: 'display:inline' }),
                button_to('Reject', reject_relative_suggestion_path(suggestion), method: :put,
                                                                                 form: { style: 'display:inline' })
              ], ' ')
  end

  def job_status_tag(run)
    kind = { 'succeeded' => 'yes', 'failed' => 'no', 'running' => 'warning' }[run.status]
    # A page that shows an unfinished job reloads itself (see active_admin.js).
    tag.span(run.status, class: ['status_tag', kind], data: ({ auto_refresh: 5000 } unless run.finished?))
  end

  # The markup of ActiveAdmin's status_tag, which is an Arbre component and not a helper.
  def badge(text, kind = nil)
    tag.span(text, class: ['status_tag', kind])
  end
end
