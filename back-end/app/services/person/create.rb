# frozen_string_literal: true

class Person < ApplicationRecord
  class Create < ApplicationService
    def initialize(attributes)
      super()
      @attributes = attributes
    end

    def call
      Person.transaction do
        fields = attributes.to_h.symbolize_keys
        godparents = fields.delete(:godparents)
        Person.create!(fields.except(:name_tokens, :share_name_tokens)).tap do |person|
          person.replace_godparents!(godparents) if godparents
          Couple.create!((person.gender == 'female' ? :woman : :man) => person)
          add_namesake_tokens(person)
          Person::NameToken.keys_for(attributes[:name_tokens]).uniq.each do |key|
            token = person.name_tokens.manual.find_or_create_by!(key:)
            Person::NameToken::Share.call(token, 'first_name') if share_name_tokens? && attributes[:first_name].present?
          end
        end
      end
    end

    private

    attr_reader :attributes

    def share_name_tokens?
      ActiveModel::Type::Boolean.new.cast(attributes[:share_name_tokens])
    end

    def add_namesake_tokens(person)
      return if attributes[:first_name].blank? || attributes[:last_name].blank?

      first_name_keys = Person::NameToken.keys_for(person.first_name).sort
      last_name_keys = Person::NameToken.keys_for(person.last_name).sort
      namesake_ids = Person.name_search([person.first_name, person.last_name].join(' ')).where.not(id: person.id)
                           .select do |namesake|
        Person::NameToken.keys_for(namesake.first_name).sort == first_name_keys &&
          Person::NameToken.keys_for(namesake.last_name).sort == last_name_keys
      end.map(&:id)

      Person::NameToken.manual.where(person_id: namesake_ids).distinct.pluck(:key).each do |key|
        person.name_tokens.manual.find_or_create_by!(key:)
      end
    end
  end
end
