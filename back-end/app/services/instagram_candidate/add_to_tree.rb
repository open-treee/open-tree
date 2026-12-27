# frozen_string_literal: true

module InstagramCandidate
  class AddToTree < ApplicationService
    Error = Class.new(StandardError)

    def initialize(candidate, save_avatar: false)
      super()
      @candidate = candidate
      @save_avatar = save_avatar
    end

    def call
      candidate.with_lock do
        candidate.person || add_to_tree
      end
    end

    private

    attr_reader :candidate, :save_avatar

    def add_to_tree
      raise Error, 'This Instagram account is already in the family tree.' if existing_username?

      validate_saved_photo
      create_person
    end

    def create_person
      Person.transaction do
        person = Person::Create.call(
          first_name: candidate.first_name,
          last_name: candidate.last_name,
          instagram_urls: ["https://www.instagram.com/#{candidate.username}/"]
        )
        save_profile_photo(person) if save_avatar
        candidate.update!(person:, review_status: 'added', review_reason: 'Added to the family tree.')
        candidate
      end
    end

    def validate_saved_photo
      return unless save_avatar && !candidate.profile_photo.attached?

      raise Error, 'This candidate has no saved profile photo.'
    end

    def existing_username?
      Person.with_instagram.pluck(:instagram_urls).flatten.any? do |url|
        Instagram::Profile.new(url).username.casecmp?(candidate.username)
      rescue Instagram::Profile::Error
        false
      end
    end

    def save_profile_photo(person)
      person.avatar.attach(candidate.profile_photo.blob)
      descriptor = normalized_descriptor
      return unless descriptor

      person.create_face!(avatar_checksum: person.avatar.blob.checksum, descriptor:)
    end

    def normalized_descriptor
      values = candidate.face_descriptor
      return unless values.is_a?(Array) && values.size == Person::Face::DESCRIPTOR_SIZE

      descriptor = values.map { |value| Float(value, exception: false) }
      descriptor if descriptor.all? { |value| value&.finite? }
    end
  end
end
