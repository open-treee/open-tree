# frozen_string_literal: true

class MergeCoupleRequest
  class Merger < Person::Merger
    Error = Class.new(StandardError)

    attr_reader :request

    def initialize(request)
      super()
      @request = request
    end

    def merge!
      MergeCoupleRequest.transaction do
        check!
        super
        request.update!(status: 'applied', applied_at: Time.current)
      end
    end

    private

    def check!
      request.lock!
      raise Error, 'This merge has already been applied.' unless request.draft?
      raise Error, 'A couple or person in this merge no longer exists.' unless complete?
    end

    def items
      @items ||= request.merge_ambiguous_items.includes(:person_a, :person_b).to_a
    end

    def complete?
      request.couple_a && request.couple_b && items.all? { |item| item.person_a && item.person_b }
    end

    def merge_couples!
      values = couple_values
      request.update!(merged_couple: request.couple_b.attributes)
      request.couple_a.absorb!(request.couple_b)
      yield
      request.couple_a.update!(values)
    end

    def couple_values
      partners = Couple::PERSON_ROLES.to_h do |role|
        column = "#{role}_id"
        [column, mapped(request.couple_a.public_send(column) || request.couple_b.public_send(column))]
      end
      MergeCoupleRequest::MERGE_FIELDS.index_with { |field| request.chosen_value(field) }.merge(partners)
    end
  end
end
