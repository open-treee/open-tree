# frozen_string_literal: true

class OwnedDecorator < ApplicationDecorator
  private

  def owner(record = model)
    return { kind: 'family', **record.couple.decorate.summary } if record.couple
    return unless record.person

    person = record.person.decorate.summary
    { kind: 'person', **person.slice(:id, :name), people: [person] }
  end
end
