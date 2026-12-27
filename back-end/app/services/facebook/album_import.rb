module Facebook
  class AlbumImport
    Error = Class.new(StandardError)
    ALBUM_PATH = '/media/set'
    ALBUM_ID = /\Aa\.\d+\z/
    HTTPS_PORT = 443

    def self.canonical_url(link)
      uri = URI.parse(link.to_s.strip)
      album_id = Rack::Utils.parse_query(uri.query)['set']
      if uri.is_a?(URI::HTTPS) && uri.port == HTTPS_PORT && uri.userinfo.nil? &&
         Profile::HOSTS.include?(uri.host.to_s.downcase) && uri.path.chomp('/') == ALBUM_PATH &&
         ALBUM_ID.match?(album_id.to_s)
        return "https://www.facebook.com#{ALBUM_PATH}/?set=#{album_id}"
      end

      raise Error, 'Enter a Facebook album link.'
    rescue URI::InvalidURIError, ArgumentError
      raise Error, 'Enter a Facebook album link.'
    end

    def self.save_photo(person, photo_id, image_url, album: nil)
      unless Profile::NUMERIC_ID.match?(photo_id.to_s) && PhotoDownload.cdn_photo_url?(image_url)
        raise Error, 'This Facebook photo is invalid.'
      end

      saved = Photo.owned_by(person).find_by(facebook_photo_id: photo_id)
      return download_photo((album || person).photos, photo_id, image_url) unless saved

      saved.update!(person: nil, album:) if album && saved.person
      false
    end

    def self.download_photo(photos, photo_id, image_url)
      image = PhotoDownload.call(image_url)
      photos.transaction do
        photo = photos.create_or_find_by!(facebook_photo_id: photo_id)
        next false if photo.photo.attached?

        photo.update!(photo: ImageUpload.from_io(image))
        true
      end
    end
    private_class_method :download_photo
  end
end
