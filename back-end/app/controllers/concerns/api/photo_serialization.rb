module Api
  module PhotoSerialization
    private

    def photo_json(photo)
      {
        id: photo.id,
        image_url: attachment_url(photo.photo),
        back_url: attachment_url(photo.back),
        download_url: attachment_url(photo.photo, disposition: :attachment),
        filename: photo.photo.filename&.to_s,
        description: photo.description,
        facebook_url: photo.facebook_url,
        **photo.slice(:likes_count, :facebook_likes_count, :facebook_shares_count).symbolize_keys,
        comments: photo.comments.map { |comment| comment_json(comment) },
        tags: tags_json(photo)
      }
    end

    def tags_json(photo)
      photo.tags.reject { |tag| tag.person&.deleted? }.map { |tag| tag_json(tag) }
    end

    def tag_json(tag)
      tag.slice(:id, :photo_id, :x, :y, :width, :height).merge(name: tag.display_name, person: tag.person&.decorate&.summary)
    end

    def comment_json(comment)
      { id: comment.id, body: comment.body, author: author_json(comment.author) }
    end

    def author_json(author, person = author_person(author))
      account = author.account
      { id: author.id, name: author.display_name, avatar_url: attachment_url(author.picture),
        network: account&.network, profile_url: account&.url,
        person: person && { id: person.uuid, name: person.display_name } }
    end

    def author_person(author)
      return author.person unless author.person.nil? || author.person.deleted?

      @people_by_social_account ||= Person.not_deleted.by_social_account
      @people_by_social_account[author.account&.key]
    end

    def attachment_url(attachment, **options)
      rails_blob_path(attachment, only_path: true, **options) if attachment.attached?
    end
  end
end
