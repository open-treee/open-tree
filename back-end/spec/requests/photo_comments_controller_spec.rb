require 'rails_helper'

RSpec.describe 'Photo comments' do
  let(:person) { FactoryBot.create(:person) }
  let(:photo) { FactoryBot.create(:photo, person:) }
  let(:image_path) { Rails.root.join('spec/fixtures/avatar.jpg') }
  let(:avatar) { fixture_file_upload(image_path, 'image/jpeg') }
  let(:author_fields) { { first_name: ' Ivan ', last_name: 'Yordanov', avatar: } }
  let(:csrf_headers) do
    get api_session_path
    { 'X-CSRF-Token' => response.headers['X-CSRF-Token'] }
  end

  around do |example|
    previous_setting = Api::PhotoCommentsController.allow_forgery_protection
    Api::PhotoCommentsController.allow_forgery_protection = true
    example.run
  ensure
    Api::PhotoCommentsController.allow_forgery_protection = previous_setting
  end

  it 'requires an admin session to list authors or create comments' do
    get api_authors_path
    expect(response).to have_http_status(:unauthorized)

    expect do
      post api_photo_comments_path(photo), params: { comment: { body: 'A family photo', author: author_fields } }
    end.not_to change(PhotoComment, :count)
    expect(response).to have_http_status(:unauthorized)
  end

  context 'when an admin is signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'creates a comment and author with an avatar, then reuses the author' do
      post api_photo_comments_path(photo), params: { comment: { body: ' A family photo ', author: author_fields } },
                                          headers: csrf_headers

      expect(response).to have_http_status(:created)
      author = photo.comments.sole.author
      expect(author.avatar.download).to eq(image_path.binread)
      expect(response.parsed_body).to include('body' => 'A family photo', 'author' => hash_including('name' => 'Ivan Yordanov'))

      get api_authors_path
      expect(response.parsed_body).to match([hash_including('id' => author.id, 'avatar_url' => start_with('/rails/'))])

      expect do
        post api_photo_comments_path(photo), params: { comment: { body: 'Taken in summer', author_id: author.id } },
                                            headers: csrf_headers
      end.not_to change(Author, :count)
      expect(response).to have_http_status(:created)

      get api_person_photos_path(person.uuid)
      comments = response.parsed_body.sole.fetch('comments')
      expect(comments.pluck('body')).to eq(['A family photo', 'Taken in summer'])
      expect(comments.pluck('author').pluck('id').uniq).to eq([author.id])
    end

    it 'takes a person from the tree as the author and follows their name' do
      commenter = FactoryBot.create(:person, first_name: 'Лилия', last_name: 'Ландышева')
      commenter.avatar.attach(io: image_path.open, filename: 'avatar.jpg')
      2.times do
        post api_photo_comments_path(photo), params: { comment: { body: 'Это я', person_id: commenter.uuid } },
                                            headers: csrf_headers
        expect(response).to have_http_status(:created)
      end
      expect(photo.comments.map(&:author).uniq).to eq([Author.sole])

      commenter.update!(last_name: 'Иванова')
      get api_person_photos_path(person.uuid)
      expect(response.parsed_body.sole['comments'].last['author']).to include(
        'name' => 'Лилия Иванова', 'avatar_url' => start_with('/rails/'),
        'person' => { 'id' => commenter.uuid, 'name' => 'Лилия Иванова' }
      )

      commenter.destroy!
      expect(Author.sole).to have_attributes(person: nil, display_name: 'Лилия Ландышева')
    end

    it 'refuses a deleted person as the author' do
      commenter = FactoryBot.create(:person, deleted_at: Time.current)

      expect do
        post api_photo_comments_path(photo), params: { comment: { body: 'Это я', person_id: commenter.uuid } },
                                            headers: csrf_headers
      end.not_to change(PhotoComment, :count)
      expect(response).to have_http_status(:not_found)
    end

    it 'keeps the Facebook profile of a new author and gives their next comment to the same author' do
      link = 'https://www.facebook.com/Ivan.Yordanov?comment_id=1'
      2.times do
        post api_photo_comments_path(photo), headers: csrf_headers, params: {
          comment: { body: 'A family photo', author: { first_name: 'Ivan', last_name: 'Yordanov', profile_url: link } }
        }
        expect(response).to have_http_status(:created)
      end

      expect(response.parsed_body['author']).to include('profile_url' => 'https://www.facebook.com/ivan.yordanov')
      expect(photo.comments.map(&:author).uniq).to eq([Author.sole])
    end

    it 'refuses an author link that is not a Facebook profile' do
      author = author_fields.merge(profile_url: 'https://example.com/ivan.yordanov')

      expect do
        post api_photo_comments_path(photo), params: { comment: { body: 'Family', author: } }, headers: csrf_headers
      end.not_to change(Author, :count)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to start_with('Enter a profile link')
    end

    it 'does not save an author or avatar for a blank comment' do
      expect do
        post api_photo_comments_path(photo), params: { comment: { body: ' ', author: author_fields } },
                                            headers: csrf_headers
      end.not_to change { [Author.count, PhotoComment.count, ActiveStorage::Blob.count] }
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'rejects a comment without a CSRF token' do
      expect do
        post api_photo_comments_path(photo), params: { comment: { body: 'A family photo', author: author_fields } }
      end.not_to change(PhotoComment, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'deletes a comment only on its photo with a CSRF token' do
      post api_photo_comments_path(photo), params: { comment: { body: 'A family photo', author: author_fields } },
                                          headers: csrf_headers
      comment = photo.comments.sole
      other_photo = FactoryBot.create(:photo, person:)

      expect do
        delete api_photo_comment_path(other_photo, comment), headers: csrf_headers
      end.not_to change(PhotoComment, :count)
      expect(response).to have_http_status(:not_found)

      expect do
        delete api_photo_comment_path(photo, comment)
      end.not_to change(PhotoComment, :count)
      expect(response).to have_http_status(:unprocessable_entity)

      delete api_photo_comment_path(photo, comment), headers: csrf_headers
      expect(response).to have_http_status(:no_content)
      expect(photo.reload.comments).to be_empty
      expect(Author.exists?(comment.author_id)).to be true
    end
  end
end
