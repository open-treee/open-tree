# frozen_string_literal: true

class Person
  class ChromeExtensionCreate < ApplicationService
    Error = Class.new(StandardError)
    AlreadyExists = Class.new(Error)
    NameRequired = Class.new(Error)
    GenderRequired = Class.new(Error) do
      attr_reader :signals

      def initialize(signals)
        @signals = signals
        super('Choose whether this person is a man or a woman.')
      end
    end

    def initialize(attributes)
      super()
      @attributes = attributes
    end

    def call
      username = normalized_username(attributes[:username])
      raise Error, 'The Instagram username is invalid.' unless username

      create_person(username)
    end

    private

    attr_reader :attributes

    def create_person(username)
      instagram_url = "https://www.instagram.com/#{username}/"
      profile = instagram_profile(instagram_url)
      Person.transaction do
        if instagram_account_exists?(username)
          raise AlreadyExists, 'This Instagram account is already in the family tree.'
        end

        person_names = names(username)
        person = Person::Create.call(**person_names, gender: gender(person_names, profile&.bio), city: profile&.city,
                                                     instagram_urls: [instagram_url])
        Person::ChromeExtensionAvatar.call(person:, avatar: attributes[:avatar])
      end
    end

    def instagram_profile(instagram_url)
      Instagram::Profile.load(instagram_url)
    rescue Instagram::Profile::Error
      nil
    end

    def gender(person_names, bio)
      chosen = attributes[:gender].to_s
      return chosen.presence_in(Person::GENDERS) if chosen.present?

      guess = Person::GenderGuess.call(**person_names, bio:, photo_gender: attributes[:photo_gender],
                                                       photo_probability: attributes[:photo_gender_probability])
      guess[:gender] || raise(GenderRequired, guess[:signals])
    end

    def names(username)
      given = { first_name: attributes[:first_name].to_s.squish, last_name: attributes[:last_name].to_s.squish }
      return given if given.values.any?(&:present?)

      Person::NameFromUsername.call(username) || raise(NameRequired, 'Enter the first or last name of this person.')
    end

    def instagram_account_exists?(username)
      Person.with_instagram.pluck(:instagram_urls).flatten.any? { |url| normalized_username(url) == username }
    end

    def normalized_username(value)
      profile_url = if value.to_s.start_with?('http')
                      value
                    else
                      "https://www.instagram.com/#{value.to_s.delete_prefix('@')}/"
                    end
      Instagram::Profile.new(profile_url).username.downcase
    rescue Instagram::Profile::Error
      nil
    end
  end
end
