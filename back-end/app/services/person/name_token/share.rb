# frozen_string_literal: true

class Person < ApplicationRecord
  class NameToken < ApplicationRecord
    class Share < ApplicationService
      def initialize(name_token, field)
        super()
        @name_token = name_token
        @field = field
      end

      def call
        return 0 if own_keys.empty?

        added_person_ids = namesake_ids(own_keys).select { |person_id| add_token_to?(person_id, name_token.key) }
        namesake_ids([name_token.key]).each do |person_id|
          added_person_ids << person_id if own_keys.any? { |key| add_token_to?(person_id, key) }
        end
        added_person_ids.uniq.count
      end

      private

      attr_reader :name_token, :field

      def own_keys
        @own_keys ||= keys_by_person(name_token.person_id).fetch(name_token.person_id, [])
      end

      def namesake_ids(keys)
        candidates = NameToken.where(field:, key: keys).where.not(person_id: name_token.person_id)
        keys_by_person(candidates.select(:person_id)).select { |_, person_keys| person_keys == keys.sort }.keys
      end

      def keys_by_person(person_ids)
        NameToken.where(field:, person_id: person_ids).pluck(:person_id, :key)
                 .group_by(&:first).transform_values { |rows| rows.map(&:last).sort }
      end

      def add_token_to?(person_id, key)
        NameToken.manual.find_or_create_by!(person_id:, key:)
                 .previously_new_record?
      end
    end
  end
end
