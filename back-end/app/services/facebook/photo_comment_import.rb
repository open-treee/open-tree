module Facebook
  class PhotoCommentImport
    Error = Class.new(StandardError)
    MAX_COMMENTS = 100
    MAX_NAME_LENGTH = 255
    MAX_BODY_LENGTH = 20_000
    MAX_ID_LENGTH = 32

    def self.call(photo, comments)
      unless comments.is_a?(Array) && comments.any? && comments.size <= MAX_COMMENTS
        raise Error, 'This Facebook comment batch is invalid.'
      end

      created_count = photo.with_lock { comments.count { |comment| save_comment(photo, comment) } }
      comments.each { |comment| save_avatar(photo, comment) }
      created_count
    end

    def self.save_comment(photo, attributes)
      facebook_id = attributes[:facebook_id].to_s
      name = attributes[:author_name].to_s.squish
      body = attributes[:body].to_s.strip
      validate_comment(facebook_id, name, body)
      saved = photo.comments.find_by(facebook_comment_id: facebook_id)
      saved.update!(body:) if saved && body.start_with?(saved.body)
      return false if saved

      author = AuthorImport.find_or_create(name, Profile.url_for(attributes[:author_url]) || "comment:#{facebook_id}")
      photo.comments.create_or_find_by!(facebook_comment_id: facebook_id) do |comment|
        comment.author = author
        comment.body = body
      end.previously_new_record?
    end

    def self.validate_comment(facebook_id, name, body)
      return if Profile::NUMERIC_ID.match?(facebook_id) && facebook_id.length <= MAX_ID_LENGTH &&
                name.present? && name.length <= MAX_NAME_LENGTH && body.present? && body.length <= MAX_BODY_LENGTH

      raise Error, 'A Facebook comment has an invalid identifier, author or text.'
    end

    def self.save_avatar(photo, attributes)
      author = photo.comments.find_by(facebook_comment_id: attributes[:facebook_id].to_s)&.author
      AuthorImport.save_avatar(author, attributes[:author_avatar_url]) if author
    end

    private_class_method :save_comment, :validate_comment, :save_avatar
  end
end
