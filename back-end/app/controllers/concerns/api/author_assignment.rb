# frozen_string_literal: true

module Api
  module AuthorAssignment
    extend ActiveSupport::Concern

    AUTHOR_FIELDS = [:author_id, :person_id, { author: %i[first_name last_name profile_url avatar] }].freeze

    included do
      rescue_from ImageUpload::InvalidImage, SocialAccount::InvalidLink do |error|
        render json: { error: error.message }, status: :unprocessable_entity
      end
    end

    private

    def save_with_author!(record, attributes)
      record.class.transaction do
        record.author = find_or_build_author(attributes)
        record.validate!
        save_new_author(record.author, attributes.dig(:author, :avatar)) if record.author.new_record?
        record.save!
      end
    end

    def find_or_build_author(attributes)
      person_id = attributes[:person_id]
      return Author.for_person(Person.not_deleted.find_by!(uuid: person_id)) if person_id.present?
      return Author.find(attributes[:author_id]) if attributes[:author_id].present?

      names = attributes[:author]&.slice(:first_name, :last_name)
      link = attributes.dig(:author, :profile_url).presence
      return Author.new(names) unless link

      account = SocialAccount.from_link(link) || raise(SocialAccount::InvalidLink)
      Author.find_or_initialize_by(profile_key: account.url) { |author| author.assign_attributes(names) }
    end

    def save_new_author(author, avatar)
      author.validate!
      author.avatar = ImageUpload.call(avatar) if avatar.present?
      author.save!
    end
  end
end
