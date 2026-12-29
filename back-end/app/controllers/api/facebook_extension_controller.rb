# frozen_string_literal: true

module Api
  class FacebookExtensionController < ChromeExtensionController
    MAX_PROFILES = 100
    NAME_PARTS = 2
    InvalidProfile = Class.new(StandardError)

    rescue_from InvalidProfile do
      render json: { error: 'This is not a Facebook profile link.' }, status: :unprocessable_entity
    end

    rescue_from Facebook::AlbumImport::Error, Facebook::PhotoDownload::Error, Facebook::PhotoCommentImport::Error,
                Facebook::PhotoLikeImport::Error, ImageUpload::InvalidImage, Person::AssignRelative::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def lookup
      urls = Array(params[:urls]).first(MAX_PROFILES).map(&:to_s)
      people = urls.index_with do |url|
        person_with(Facebook::Profile.id_for(url))&.decorate&.chrome_extension_attributes
      end
      render json: { people: }
    end

    def create
      return render_already_linked if profile_owner

      render json: create_person.decorate.chrome_extension_attributes, status: :created
    end

    def update
      person = photo_person
      return render_already_linked if profile_owner && profile_owner != person

      person.facebook_urls += [profile_url] unless profile_owner
      person.update!(unknown_details(person))
      Facebook::AuthorImport.save_avatar(person, params[:person][:photo_url])
      render json: person.decorate.chrome_extension_attributes
    end

    def create_spouse
      person = photo_person
      spouse = Person.transaction do
        (profile_owner&.reload || create_person).tap { |partner| Facebook::SpouseImport.call(person, partner) }
      end
      render json: spouse.decorate.chrome_extension_attributes, status: spouse.previously_new_record? ? :created : :ok
    end

    def create_album
      facebook_url = Facebook::AlbumImport.canonical_url(params[:facebook_url])
      title = params.permit(:title)[:title].to_s.squish.first(Album::TITLE_MAX_LENGTH).presence || 'Facebook album'
      album = photo_person.albums.create_or_find_by!(facebook_url:) { |record| record.title = title }
      render json: { id: album.id, imported_photo_ids: album.photos.facebook_photo_ids },
             status: album.previously_new_record? ? :created : :ok
    end

    def photos
      render json: { imported_photo_ids: Photo.owned_by(photo_person).facebook_photo_ids }
    end

    def create_photo
      attributes = params.permit(:photo_id, :facebook_url)
      imported = Facebook::AlbumImport.save_photo(photo_person, attributes[:photo_id], attributes[:facebook_url],
                                                  album: imported_album)
      head(imported ? :created : :ok)
    end

    def update_photo
      imported_photo.update!(description: params.require(:description))
      head :no_content
    end

    def create_photo_comments
      fields = %i[facebook_id author_name author_url author_avatar_url body]
      comments = params.permit(facebook_comments: fields)[:facebook_comments]
      render json: { created_count: Facebook::PhotoCommentImport.call(imported_photo, comments) }
    end

    def create_photo_likes
      imported_photo.update!(params.permit(:facebook_likes_count, :facebook_shares_count))
      likes = params.permit(facebook_likes: %i[author_name author_url author_avatar_url reaction])[:facebook_likes]
      render json: { created_count: Facebook::PhotoLikeImport.call(imported_photo, likes) }
    end

    private

    def photo_person = Person.not_deleted.find_by!(uuid: params[:uuid])
    def imported_photo = @imported_photo ||= Photo.owned_by(photo_person).find_by!(facebook_photo_id: params[:photo_id])

    def imported_album
      photo_person.albums.where.not(facebook_url: nil).find(params[:album_id]) if params.key?(:album_id)
    end

    def create_person
      first_name, last_name = params.require(:person)[:name].to_s.squish.split(' ', NAME_PARTS)
      Person::Create.call(first_name:, last_name:, facebook_urls: [profile_url])
    end

    def unknown_details(person)
      details = params.require(:person).permit(:birth_date, :city, :gender)
      { birth_date: PartialDate.normalize(details[:birth_date]), city: details[:city].to_s.squish,
        gender: details[:gender].presence_in(Person::GENDERS) }
        .compact_blank.reject { |field, _| person[field].present? }
    end

    def profile_link = params.require(:person)[:url]
    def profile_id = Facebook::Profile.id_for(profile_link) || raise(InvalidProfile)
    def profile_url = Facebook::Profile.url_for(profile_link) || raise(InvalidProfile)
    def profile_owner = person_with(profile_id)

    def person_with(facebook_id) = (@people_by_facebook_id ||= Person.by_facebook_id)[facebook_id]

    def render_already_linked
      render json: { error: "This Facebook profile is already in the tree: #{profile_owner.display_name}." },
             status: :conflict
    end
  end
end
