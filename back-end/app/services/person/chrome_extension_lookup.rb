# frozen_string_literal: true

class Person
  class ChromeExtensionLookup < ApplicationService
    Error = Class.new(StandardError)

    MAX_LOOKUP_USERNAMES = 100
    MAX_PROFILE_NAME_LENGTH = 200

    def initialize(usernames:, profiles:)
      super()
      @usernames = usernames
      @profiles = profiles
    end

    def call
      usernames = normalized_usernames
      profiles = normalized_profiles.slice(*usernames)
      people_by_username = instagram_people_by_username
      matches_by_name = assignable_people_by_name(profiles)
      usernames.index_with do |username|
        lookup_result(username, people_by_username, profiles, matches_by_name)
      end
    end

    private

    def lookup_result(username, people_by_username, profiles, matches_by_name)
      person = people_by_username[username]
      return person.decorate.chrome_extension_attributes if person

      profile = profiles[username]
      matches = profile && matches_by_name[name_key(profile[:first_name], profile[:last_name])]
      { assignable_people: matches } if matches.present?
    end

    def normalized_usernames
      raise Error, 'Instagram usernames must be a list.' unless @usernames.is_a?(Array)
      if @usernames.size > MAX_LOOKUP_USERNAMES
        raise Error, "A maximum of #{MAX_LOOKUP_USERNAMES} profiles can be checked at once."
      end

      @usernames.filter_map { |value| normalize_username(value) }.uniq
    end

    def normalized_profiles
      return {} if @profiles.nil?

      validate_profiles
      @profiles.each_with_object({}) do |profile, normalized|
        details = normalized_profile(profile)
        normalized[details[:username]] = details.except(:username) if details
      end
    end

    def validate_profiles
      raise Error, 'Instagram profile details must be a list.' unless @profiles.is_a?(Array)
      return unless @profiles.size > MAX_LOOKUP_USERNAMES

      raise Error, "A maximum of #{MAX_LOOKUP_USERNAMES} profiles can be checked at once."
    end

    def normalized_profile(profile)
      return unless profile.is_a?(ActionController::Parameters)

      username = normalize_username(profile[:username])
      display_name = profile[:display_name].to_s.squish
      return unless username && display_name.present? && display_name.length <= MAX_PROFILE_NAME_LENGTH

      first_name, last_name = display_name.split(/\s+/, 2)
      { username:, first_name:, last_name: } if last_name.present?
    end

    def instagram_people_by_username
      Person.with_instagram.select(:id, :uuid, :first_name, :last_name, :instagram_urls)
            .each_with_object({}) do |person, people|
        person.instagram_urls.each do |url|
          username = normalize_username(url)
          people[username] ||= person if username
        end
      end
    end

    def assignable_people_by_name(profiles)
      requested_names = profiles.values.map { |profile| name_key(profile[:first_name], profile[:last_name]) }.uniq
      return {} if requested_names.empty?

      unassigned_people.each_with_object(Hash.new { |hash, key| hash[key] = [] }) do |person, matches|
        add_assignable_person(matches, person, requested_names)
      end
    end

    def add_assignable_person(matches, person, requested_names)
      key = name_key(person.first_name, person.last_name)
      return unless requested_names.include?(key)

      matches[key] << { uuid: person.uuid, name: person.display_name }
    end

    def unassigned_people
      Person.without_instagram.not_deleted.order(:id)
    end

    def name_key(first_name, last_name)
      [Person::NameToken.keys_for(first_name), Person::NameToken.keys_for(last_name)]
    end

    def normalize_username(value)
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
