# frozen_string_literal: true

class Person < ApplicationRecord
  class HardDelete < ApplicationService
    def initialize(person)
      super()
      @person = person
    end

    def call
      Person.transaction do
        couple_ids = @person.couples.map(&:id)
        @person.destroy!
        Couple.where(id: couple_ids, man_id: nil, woman_id: nil).destroy_all
      end
    end
  end
end
