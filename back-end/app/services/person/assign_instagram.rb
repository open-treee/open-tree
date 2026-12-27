# frozen_string_literal: true

class Person
  class AssignInstagram < ApplicationService
    Error = Class.new(StandardError)
    AlreadyAssigned = Class.new(Error)

    def initialize(person:, username:)
      super()
      @person = person
      @username = username
    end

    def call
      username = normalized_username(@username)
      raise Error, 'The Instagram username is invalid.' unless username

      Person.transaction do
        @person.lock!
        validate_assignment(username)
        next if usernames(@person).include?(username)

        @person.update!(instagram_urls: [*@person.instagram_urls, "https://www.instagram.com/#{username}/"])
      end
      @person
    end

    private

    def validate_assignment(username)
      existing_person = Person.with_instagram.where.not(id: @person.id).find do |candidate|
        usernames(candidate).include?(username)
      end
      raise AlreadyAssigned, 'This Instagram account is already assigned to another person.' if existing_person
    end

    def usernames(person)
      person.instagram_urls.filter_map { |url| normalized_username(url) }
    end

    def normalized_username(value)
      profile_url = if value.to_s.match?(/\Ahttps?:/i)
                      value
                    else
                      "https://www.instagram.com/#{value.to_s.delete_prefix('@')}/"
                    end
      Instagram::Profile.username_for(profile_url)
    end
  end
end
