require 'rails_helper'

RSpec.describe 'Person photo albums' do
  let(:person) { FactoryBot.create(:person) }
  let(:other_person) { FactoryBot.create(:person) }
  let(:admin_user) { FactoryBot.create(:admin_user) }
  let(:image_path) { Rails.root.join('spec/fixtures/avatar.jpg') }
  let(:album_url) { 'https://www.facebook.com/media/set/?set=a.1000000000000202&type=3' }
  let(:photo_url) { 'https://scontent.example.fbcdn.net/v/photo.jpg' }
  let(:photo_id) { '1000000000000101' }
  let(:extension_headers) do
    token = ChromeExtension::Session.create(email: admin_user.email, password: admin_user.password).token
    { 'Authorization' => "Bearer #{token}" }
  end
  let(:import_path) { "/api/facebook_extension/people/#{person.uuid}/albums" }

  it 'separates album photos from directly linked photos and protects their ownership' do
    sign_in admin_user, scope: :admin_user
    direct_photo = FactoryBot.create(:photo, person:)
    post api_person_albums_path(person.uuid), params: { title: 'Family album' }
    expect(response).to have_http_status(:created)
    album_id = response.parsed_body.fetch('id')

    post api_person_album_photos_path(person.uuid, album_id),
         params: { photo: fixture_file_upload(image_path, 'image/jpeg') }
    expect(response).to have_http_status(:created)
    photo = Photo.find(response.parsed_body.fetch('id'))
    expect(photo).to have_attributes(person_id: nil, album_id:)
    expect(photo.photo.download).to eq(image_path.binread)

    get api_person_albums_path(person.uuid)
    expect(response.parsed_body.sole).to include('title' => 'Family album',
                                                'photos' => [hash_including('id' => photo.id)])
    get api_person_photos_path(person.uuid)
    expect(response.parsed_body.pluck('id')).to eq([direct_photo.id])
    delete api_person_album_photo_path(other_person.uuid, album_id, photo)
    expect(response).to have_http_status(:not_found)
  end

  it 'keeps albums without a person and assigns them with their photos to a person' do
    sign_in admin_user, scope: :admin_user
    post api_albums_path, params: { title: 'Village school' }
    expect(response).to have_http_status(:created)
    album = Album.find(response.parsed_body.fetch('id'))
    post api_album_photos_path(album), params: { photo: fixture_file_upload(image_path, 'image/jpeg') }
    expect(response).to have_http_status(:created)
    FactoryBot.create(:album, person:)

    get api_albums_path
    expect(response.parsed_body.sole).to include('id' => album.id, 'photos' => [hash_including('description' => nil)])

    patch api_album_path(album), params: { album: { title: 'School 1975', person_id: person.uuid } }
    expect(album.reload).to have_attributes(title: 'School 1975', person:)
    expect(album.photos.count).to eq(1)
    get api_albums_path
    expect(response.parsed_body).to eq([])
  end

  it 'renames an album of the person and refuses an empty title' do
    sign_in admin_user, scope: :admin_user
    album = FactoryBot.create(:album, person:)

    patch api_person_album_path(person.uuid, album), params: { album: { title: ' School  1975 ' } }
    expect(response.parsed_body).to include('id' => album.id, 'title' => 'School 1975')

    patch api_person_album_path(person.uuid, album), params: { album: { title: ' ' } }
    expect(response).to have_http_status(:unprocessable_entity)
    patch api_person_album_path(other_person.uuid, album), params: { album: { title: 'Mine' } }
    expect(response).to have_http_status(:not_found)
    expect(album.reload.title).to eq('School 1975')
  end

  describe 'removing an album' do
    let(:album) { FactoryBot.create(:album, person:) }
    let!(:photos) { %w[1 2].map { |facebook_photo_id| FactoryBot.create(:photo, album:, facebook_photo_id:) } }

    before { sign_in admin_user, scope: :admin_user }

    it 'moves its photos to the photos of the person, even when one of them is already there' do
      FactoryBot.create(:photo, person:, facebook_photo_id: '1')

      delete api_person_album_path(person.uuid, album)

      expect(response).to have_http_status(:no_content)
      expect(Album.exists?(album.id)).to be false
      expect(photos.map(&:reload)).to all(have_attributes(person:, album_id: nil))
      expect(photos.map(&:facebook_photo_id)).to eq([nil, '2'])
    end

    it 'keeps the photos of an album without a person among the photos without a person' do
      album.update!(person: nil)

      delete api_album_path(album)

      expect(Photo.unassigned).to match_array(photos)
    end

    it 'deletes the photos together with the album when asked to' do
      other_photo = FactoryBot.create(:photo, person:)

      delete api_person_album_path(person.uuid, album), params: { with_photos: true }

      expect(response).to have_http_status(:no_content)
      expect(Album.exists?(album.id)).to be false
      expect(Photo.all).to eq([other_photo])
    end

    it 'does not remove an album of another person' do
      delete api_person_album_path(other_person.uuid, album), params: { with_photos: true }

      expect(response).to have_http_status(:not_found)
      expect(album.photos.count).to eq(2)
    end
  end

  it 'requires extension authentication for album imports' do
    post import_path, params: { facebook_url: album_url, title: 'Archive' }, as: :json

    expect(response).to have_http_status(:unauthorized)
  end

  it 'imports image files and resumes without duplicating saved photos' do
    allow(Facebook::PhotoDownload).to receive(:call).with(photo_url).once.and_return(StringIO.new(image_path.binread))
    post import_path, params: { facebook_url: album_url, title: 'Archive' }, headers: extension_headers, as: :json
    expect(response).to have_http_status(:created)
    album_id = response.parsed_body.fetch('id')
    photo_path = "#{import_path}/#{album_id}/photos"

    post photo_path, params: { photo_id:, facebook_url: photo_url }, headers: extension_headers, as: :json
    expect(response).to have_http_status(:created)
    expect(person.albums.find(album_id).photos.sole.photo.download).to eq(image_path.binread)

    post import_path, params: { facebook_url: "#{album_url}&ref=share", title: 'Archive' },
         headers: extension_headers, as: :json
    expect(response.parsed_body).to eq('id' => album_id, 'imported_photo_ids' => [photo_id])
    post photo_path, params: { photo_id:, facebook_url: photo_url }, headers: extension_headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(person.albums.find(album_id).photos.count).to eq(1)
  end

  it 'rejects off-site album and image links' do
    post import_path, params: { facebook_url: 'https://example.com/', title: 'Archive' },
         headers: extension_headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)

    post import_path, params: { facebook_url: album_url, title: 'Archive' }, headers: extension_headers, as: :json
    expect(Facebook::PhotoDownload).not_to receive(:call)
    post "#{import_path}/#{response.parsed_body.fetch('id')}/photos",
         params: { photo_id:, facebook_url: 'https://example.com/photo.jpg' }, headers: extension_headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)
  end

  describe 'importing photos from a profile page' do
    let(:photos_path) { "/api/facebook_extension/people/#{person.uuid}/photos" }

    it 'saves a photo once on the person with its Facebook link, description and comments' do
      allow(Facebook::PhotoDownload).to receive(:call).and_call_original
      allow(Facebook::PhotoDownload).to receive(:call).with(photo_url).once.and_return(StringIO.new(image_path.binread))
      comment = { facebook_id: '12345', author_name: 'Виктор Степанов', body: 'На фото моя семья.' }
      attributes = { photo_id:, facebook_url: photo_url }

      2.times { post photos_path, params: attributes, headers: extension_headers, as: :json }
      expect(response).to have_http_status(:ok)
      patch "#{photos_path}/#{photo_id}", params: { description: 'Солнечное, 1975' }, headers: extension_headers,
                                          as: :json
      post "#{photos_path}/#{photo_id}/comments", params: { facebook_comments: [comment] },
                                                  headers: extension_headers, as: :json
      get photos_path, headers: extension_headers
      expect(response.parsed_body).to eq('imported_photo_ids' => [photo_id])

      sign_in admin_user, scope: :admin_user
      get api_person_photos_path(person.uuid)
      expect(response.parsed_body.sole).to include(
        'facebook_url' => "https://www.facebook.com/photo/?fbid=#{photo_id}", 'description' => 'Солнечное, 1975',
        'comments' => [hash_including('body' => comment[:body])]
      )
    end

    it 'moves the photo into its album when that album is imported later' do
      photo = FactoryBot.create(:photo, person:, facebook_photo_id: photo_id)
      album = FactoryBot.create(:album, person:, facebook_url: album_url)
      expect(Facebook::PhotoDownload).not_to receive(:call)

      post "#{import_path}/#{album.id}/photos", params: { photo_id:, facebook_url: photo_url },
                                                headers: extension_headers, as: :json
      expect(response).to have_http_status(:ok)
      expect(photo.reload).to have_attributes(person: nil, album:)
      get photos_path, headers: extension_headers
      expect(response.parsed_body).to eq('imported_photo_ids' => [photo_id])
    end

    it 'requires extension authentication' do
      get photos_path

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'importing Facebook likes' do
    let(:photo) { FactoryBot.create(:photo, person:, facebook_photo_id: photo_id) }
    let(:likes_path) { "/api/facebook_extension/people/#{person.uuid}/photos/#{photo.facebook_photo_id}/likes" }
    let(:like) do
      { author_name: 'Мария Громова', author_url: 'https://www.facebook.com/profile.php?id=56789&ref=like', reaction: 'like' }
    end

    def import_likes(likes, headers: extension_headers)
      params = { facebook_likes: likes, facebook_likes_count: 3, facebook_shares_count: 12 }
      post likes_path, params:, headers:, as: :json
    end

    it 'saves each like once with its latest reaction, and how many likes and shares Facebook shows' do
      import_likes([like])
      expect(response.parsed_body).to eq('created_count' => 1)
      import_likes([like.merge(reaction: 'love')])
      expect(response.parsed_body).to eq('created_count' => 0)

      expect(photo.likes.sole).to have_attributes(network: 'facebook', reaction: 'love')
      expect(photo.reload).to have_attributes(likes_count: 1, facebook_likes_count: 3, facebook_shares_count: 12)
    end

    it 'rejects a like without a profile link and a request without a sign-in' do
      import_likes([like.merge(author_url: 'https://example.com/maria')])
      expect(response).to have_http_status(:unprocessable_entity)
      import_likes([like], headers: {})
      expect(response).to have_http_status(:unauthorized)
      expect(PhotoLike.count).to eq(0)
    end
  end

  describe 'importing Facebook comments' do
    let(:album) { FactoryBot.create(:album, person:, facebook_url: album_url) }
    let(:photo) { FactoryBot.create(:photo, album:, facebook_photo_id: photo_id) }
    let(:photo_path) { "#{import_path}/#{album.id}/photos/#{photo.facebook_photo_id}" }
    let(:comments_path) { "#{photo_path}/comments" }
    let(:comments) do
      [
        { facebook_id: '12345', author_name: 'Виктор Степанов',
          author_url: 'https://www.facebook.com/profile.php?id=56789&ref=comment', body: "На фото моя семья.\nСолнечное." },
        { facebook_id: '12346', author_name: 'Виктор Степанов',
          author_url: 'https://www.facebook.com/profile.php?id=56789', body: 'Да, это она.' },
        { facebook_id: '12347', author_name: 'Мария', body: 'Спасибо!' }
      ]
    end

    it 'adds comments to an existing photo once and shows the original author and text in the gallery' do
      expect do
        post comments_path, params: { facebook_comments: comments }, headers: extension_headers, as: :json
      end.to change { photo.comments.count }.from(0).to(3)
      expect(response.parsed_body).to eq('created_count' => 3)
      expect(photo.comments.pluck(:author_id).uniq.size).to eq(2)

      post comments_path, params: { facebook_comments: comments }, headers: extension_headers, as: :json
      expect(response.parsed_body).to eq('created_count' => 0)

      sign_in admin_user, scope: :admin_user
      get api_person_albums_path(person.uuid)
      gallery_comments = response.parsed_body.sole.fetch('photos').sole.fetch('comments')
      expect(gallery_comments.map { |comment| [comment.dig('author', 'name'), comment['body']] }).to eq(
        comments.map { |comment| [comment[:author_name], comment[:body]] }
      )
      profile = 'https://www.facebook.com/profile.php?id=56789'
      expect(gallery_comments.map { |comment| comment.dig('author', 'profile_url') }).to eq([profile, profile, nil])
    end

    it 'adds the rest of a comment saved without its last lines and keeps one edited in the tree' do
      cut, edited = comments.first(2).map { |comment| comment.merge(body: "#{comment[:body]}\nС праздником!") }
      author = FactoryBot.create(:author)
      photo.comments.create!(author:, facebook_comment_id: cut[:facebook_id], body: comments.first[:body])
      photo.comments.create!(author:, facebook_comment_id: edited[:facebook_id], body: 'Исправлено в дереве')

      post comments_path, params: { facebook_comments: [cut, edited] }, headers: extension_headers, as: :json

      expect(response.parsed_body).to eq('created_count' => 0)
      expect(photo.comments.order(:id).pluck(:body)).to eq([cut[:body], 'Исправлено в дереве'])
    end

    it 'saves the picture of an author who has none, once, and skips the grey one Facebook shows without a picture' do
      avatar_url = 'https://scontent.example.fbcdn.net/v/author.jpg'
      comments.first(2).each { |comment| comment[:author_avatar_url] = avatar_url }
      comments.last[:author_avatar_url] = "https://scontent.example.fbcdn.net/v#{Facebook::Profile::PLACEHOLDER_PHOTO}grey.jpg"
      allow(Facebook::PhotoDownload).to receive(:call) { StringIO.new(image_path.binread) }

      2.times { post comments_path, params: { facebook_comments: comments }, headers: extension_headers, as: :json }

      expect(response).to have_http_status(:ok)
      authors = photo.comments.order(:facebook_comment_id).map(&:author)
      expect(authors.map { |author| author.avatar.attached? }).to eq([true, true, false])
      expect(authors.first.avatar.download).to eq(image_path.binread)
      expect(Facebook::PhotoDownload).to have_received(:call).once.with(avatar_url)
    end

    it 'keeps the comments when the picture of their author fails to load' do
      comments.first[:author_avatar_url] = 'https://example.com/author.jpg'

      post comments_path, params: { facebook_comments: comments }, headers: extension_headers, as: :json

      expect(response.parsed_body).to eq('created_count' => comments.size)
      expect(photo.comments.map { |comment| comment.author.avatar.attached? }).to all(be(false))
    end

    it 'requires authentication and the photo to belong to the selected person' do
      post comments_path, params: { facebook_comments: comments }, as: :json
      expect(response).to have_http_status(:unauthorized)

      post comments_path.sub(person.uuid, other_person.uuid), params: { facebook_comments: comments },
           headers: extension_headers, as: :json
      expect(response).to have_http_status(:not_found)
      expect(photo.comments).to be_empty
    end

    it 'saves the description the author gave the photo and shows it in the gallery' do
      description = "  На фото наша семья.\nСолнечное, 1975  "
      patch photo_path, params: { description: }, headers: extension_headers, as: :json
      expect(response).to have_http_status(:no_content)

      sign_in admin_user, scope: :admin_user
      get api_person_albums_path(person.uuid)
      expect(response.parsed_body.sole.fetch('photos').sole['description']).to eq(description.strip)
    end

    it 'refuses a description longer than a photo can keep' do
      description = 'а' * Photo::DESCRIPTION_MAX_LENGTH.next
      patch photo_path, params: { description: }, headers: extension_headers, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
      expect(photo.reload.description).to be_nil
    end

    it 'keeps a malformed batch from saving partial comments' do
      comments.last[:facebook_id] = 'not-a-comment-id'

      post comments_path, params: { facebook_comments: comments }, headers: extension_headers, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
      expect(photo.comments).to be_empty
    end
  end
end
