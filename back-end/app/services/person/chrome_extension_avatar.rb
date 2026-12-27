# frozen_string_literal: true

class Person
  class ChromeExtensionAvatar < ApplicationService
    Error = Class.new(StandardError)

    MAX_AVATAR_SIZE = 5.megabytes
    AVATAR_EXTENSIONS = { 'image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp' }.freeze

    def initialize(person:, avatar:)
      super()
      @person = person
      @avatar = avatar
    end

    def call
      content_type = validated_content_type
      extension = AVATAR_EXTENSIONS.fetch(content_type)
      @avatar.tempfile.rewind
      @person.avatar.attach(io: @avatar.tempfile, filename: "instagram-#{username}.#{extension}", content_type:)
      @person
    end

    private

    def validated_content_type
      raise Error, 'A profile photo is required.' unless @avatar.is_a?(ActionDispatch::Http::UploadedFile)
      raise Error, 'The profile photo is too large.' if @avatar.size > MAX_AVATAR_SIZE

      @avatar.tempfile.rewind
      content_type = Marcel::MimeType.for(@avatar.tempfile)
      raise Error, 'The profile photo must be JPEG, PNG or WebP.' unless AVATAR_EXTENSIONS.key?(content_type)

      content_type
    end

    def username
      Instagram::Profile.new(@person.instagram_urls.last.to_s).username.downcase
    rescue Instagram::Profile::Error
      raise Error, 'This person has no Instagram profile.'
    end
  end
end
