# frozen_string_literal: true

module Facebook
  class PhotoLikeImport
    Error = Class.new(StandardError)
    MAX_LIKES = 100
    MAX_NAME_LENGTH = 255
    NETWORK = 'facebook'

    def self.call(photo, entries)
      raise Error, 'This Facebook like batch is invalid.' unless entries.is_a?(Array) && entries.size <= MAX_LIKES

      accounts = entries.map { |entry| account_for(entry) }
      likes = entries.zip(accounts).map do |entry, account|
        save(photo, AuthorImport.find_or_create(*account), entry[:reaction])
      end
      entries.zip(likes) { |entry, like| AuthorImport.save_avatar(like.author, entry[:author_avatar_url]) }
      likes.count(&:previously_new_record?)
    end

    def self.account_for(entry)
      name = entry[:author_name].to_s.squish
      url = Profile.url_for(entry[:author_url])
      unless url && name.length.between?(1, MAX_NAME_LENGTH)
        raise Error, 'A Facebook like has an invalid name or profile link.'
      end

      [name, url]
    end

    def self.save(photo, author, reaction)
      photo.likes.find_or_initialize_by(author:, network: NETWORK).tap { |like| like.update!(reaction:) }
    end
    private_class_method :account_for, :save
  end
end
