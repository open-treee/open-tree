require 'set'
require 'uri'

class Person
  class InstagramNetworkImport < ApplicationService
    Error = Class.new(StandardError)

    FACE_DISTANCE_LIMIT = 0.6
    USERNAME_MAX_LENGTH = 30
    COUNT_ZERO = 0
    COUNT_INCREMENT = 1
    USERNAME_PATTERN = /\A[a-zA-Z0-9._]+\z/
    MAX_PHOTO_BYTES = Instagram::NetworkPhoto::MAX_PHOTO_BYTES
    ALLOWED_PHOTO_TYPES = Instagram::NetworkPhoto::ALLOWED_CONTENT_TYPES
    PHOTO_EXTENSIONS = Instagram::NetworkPhoto::PHOTO_EXTENSIONS

    def initialize(people, save_avatars: false)
      super()
      @people = people
      @save_avatars = save_avatars
      @counts = {
        created: COUNT_ZERO,
        skipped_duplicate_faces: COUNT_ZERO,
        skipped_existing: COUNT_ZERO,
        skipped_invalid: COUNT_ZERO,
        skipped_photo: COUNT_ZERO,
        skipped_surname: COUNT_ZERO,
        skipped_unverified: COUNT_ZERO,
        saved_avatars: COUNT_ZERO
      }
    end

    def call
      raise Error, 'No Instagram profiles were provided.' unless people.is_a?(Array)

      Person.transaction do
        existing_surnames = surname_keys
        existing_usernames = instagram_usernames
        existing_descriptors = face_descriptors

        people.each do |attributes|
          import_person(attributes, existing_surnames, existing_usernames, existing_descriptors)
        end
      end

      counts
    end

    private

    attr_reader :people, :counts, :save_avatars, :downloaded_avatars

    def import_person(attributes, existing_surnames, existing_usernames, existing_descriptors)
      attributes = attributes.to_h.symbolize_keys
      username = attributes[:username].to_s.downcase
      first_name = attributes[:first_name].to_s.squish
      last_name = attributes[:last_name].to_s.squish
      descriptor = normalized_descriptor(attributes[:face_descriptor])

      return counts[:skipped_invalid] += COUNT_INCREMENT unless valid_username?(username) && first_name.present? && last_name.present?
      return counts[:skipped_existing] += COUNT_INCREMENT if existing_usernames.include?(username)
      return counts[:skipped_surname] += COUNT_INCREMENT unless existing_surnames.include?(surname_key(last_name))
      return counts[:skipped_unverified] += COUNT_INCREMENT unless descriptor
      return counts[:skipped_duplicate_faces] += COUNT_INCREMENT if duplicate_face?(descriptor, existing_descriptors)

      avatar = photo_details(attributes[:avatar]) if save_avatars
      return counts[:skipped_photo] += COUNT_INCREMENT if save_avatars && !avatar

      person = Person::Create.call(
        first_name:,
        last_name:,
        instagram_urls: ["https://www.instagram.com/#{username}/"]
      )
      save_avatar(person, username, descriptor, avatar) if save_avatars
      counts[:created] += COUNT_INCREMENT
      existing_usernames << username
      existing_descriptors << descriptor
      counts[:saved_avatars] += COUNT_INCREMENT if save_avatars
      person
    end

    def valid_username?(username)
      username.length <= USERNAME_MAX_LENGTH && username.match?(USERNAME_PATTERN)
    end

    def surname_keys
      Person.pluck(:last_name, :maiden_name).flatten.filter_map { |name| surname_key(name) }.to_set
    end

    def instagram_usernames
      Person.with_instagram.pluck(:instagram_urls).flatten.filter_map do |url|
        uri = URI.parse(url.to_s)
        next unless uri.is_a?(URI::HTTPS) && Instagram::Profile::PROFILE_HOSTS.include?(uri.host)

        uri.path.to_s.split('/').compact_blank.first&.downcase
      rescue URI::InvalidURIError
        nil
      end.to_set
    end

    def face_descriptors
      Person::Face.joins(:person).includes(person: { avatar_attachment: :blob })
                 .filter_map { |face| face.descriptor if face.current? && valid_descriptor?(face.descriptor) }
    end

    def photo_details(avatar)
      return unless avatar.respond_to?(:tempfile) && avatar.size <= MAX_PHOTO_BYTES

      avatar.tempfile.rewind
      content_type = Marcel::MimeType.for(avatar.tempfile)
      avatar.tempfile.rewind
      return unless ALLOWED_PHOTO_TYPES.include?(content_type)

      { avatar:, content_type:, extension: PHOTO_EXTENSIONS.fetch(content_type) }
    end

    def save_avatar(person, username, descriptor, photo)
      avatar = photo.fetch(:avatar)
      avatar.tempfile.rewind
      person.avatar.attach(
        io: avatar.tempfile,
        filename: "instagram-#{username}.#{photo.fetch(:extension)}",
        content_type: photo.fetch(:content_type)
      )
      person.create_face!(avatar_checksum: person.avatar.blob.checksum, descriptor:)
    end

    def surname_key(name)
      Person::NameToken.keys_for(name).join(' ').presence
    end

    def valid_descriptor?(descriptor)
      normalized_descriptor(descriptor).present?
    end

    def normalized_descriptor(descriptor)
      return unless descriptor.is_a?(Array) && descriptor.size == Person::Face::DESCRIPTOR_SIZE

      values = descriptor.map { |value| Float(value, exception: false) }
      values if values.all? { |value| value&.finite? }
    end

    def duplicate_face?(descriptor, existing_descriptors)
      existing_descriptors.any? do |existing|
        distance = Math.sqrt(descriptor.zip(existing).sum do |first, second|
          difference = first - second
          difference * difference
        end)
        distance <= FACE_DISTANCE_LIMIT
      end
    end
  end
end
