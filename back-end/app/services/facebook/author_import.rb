# frozen_string_literal: true

module Facebook
  class AuthorImport
    NAME_PARTS = 2

    def self.find_or_create(name, profile_key)
      first_name, last_name = name.split(' ', NAME_PARTS)
      Author.find_or_create_by!(profile_key:) do |author|
        author.first_name = first_name
        author.last_name = last_name.to_s
      end
    end

    def self.save_avatar(author, url)
      url = url.to_s
      return if author.avatar.attached? || url.blank? || url.include?(Profile::PLACEHOLDER_PHOTO)

      author.avatar.attach(ImageUpload.from_io(PhotoDownload.call(url)))
    rescue PhotoDownload::Error, ImageUpload::InvalidImage
      nil
    end
  end
end
