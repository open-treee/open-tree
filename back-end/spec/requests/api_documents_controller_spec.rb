# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API documents' do
  include Devise::Test::IntegrationHelpers
  include ActiveSupport::Testing::TimeHelpers

  let(:arthur) { FactoryBot.create(:person, first_name: 'Arthur', last_name: 'Maple', gender: 'male') }
  let(:rose) { FactoryBot.create(:person, first_name: 'Rose', last_name: 'Maple', gender: 'female') }
  let(:couple) { FactoryBot.create(:couple, man: arthur, woman: rose) }

  def pdf
    Rack::Test::UploadedFile.new(StringIO.new("%PDF-1.4\n"), 'application/pdf', original_filename: 'certificate.pdf')
  end

  def names = response.parsed_body.pluck('name')

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'lists all documents, those of a person with their families, or those of a family' do
      FactoryBot.create(:document, title: 'Passport', person: arthur)
      FactoryBot.create(:document, title: 'Wedding certificate', couple:)
      FactoryBot.create(:document, title: 'Diploma', person: rose)
      FactoryBot.create(:document, title: 'Old map')

      get api_documents_path
      expect(names).to eq ['Old map', 'Diploma', 'Wedding certificate', 'Passport']
      expect(response.parsed_body.pluck('owner')).to match [
        nil,
        hash_including('kind' => 'person', 'id' => rose.uuid, 'name' => 'Rose Maple'),
        hash_including('kind' => 'family', 'id' => couple.uuid, 'name' => couple.display_name),
        hash_including('kind' => 'person', 'id' => arthur.uuid, 'name' => 'Arthur Maple')
      ]

      get api_documents_path(person_id: arthur.uuid)
      expect(names).to eq ['Wedding certificate', 'Passport']

      get api_documents_path(couple_id: couple.uuid)
      expect(names).to eq ['Wedding certificate']
    end

    it 'adds a document to a person, to a family or to no one' do
      [
        [{ person_id: arthur.uuid, couple_id: '' }, { person: arthur, couple: nil }],
        [{ person_id: '', couple_id: couple.uuid }, { person: nil, couple: }],
        [{ person_id: '', couple_id: '' }, { person: nil, couple: nil }]
      ].each do |owner, expected|
        post api_documents_path, params: { document: { title: 'Certificate', file: pdf, **owner } }

        expect(response).to have_http_status :created
        expect(Document.last).to have_attributes(title: 'Certificate', **expected)
      end
    end

    it 'moves a document from a person to a family and leaves the link alone when it is not sent' do
      document = FactoryBot.create(:document, person: arthur)

      patch api_document_path(document.uuid), params: { document: { person_id: '', couple_id: couple.uuid } }
      expect(response.parsed_body['owner']).to include('kind' => 'family', 'id' => couple.uuid)

      patch api_document_path(document.uuid), params: { document: { title: 'Lease', description: 'Signed in 1960' } }
      expect(document.reload).to have_attributes(title: 'Lease', description: 'Signed in 1960', person: nil, couple:)
    end

    it 'explains what is wrong with a new document' do
      [
        [{ title: 'Lease' }, :unprocessable_entity, "File can't be blank"],
        [{ file: 'lease.pdf' }, :unprocessable_entity, 'Choose a file'],
        [{ file: pdf, person_id: arthur.uuid, couple_id: couple.uuid }, :unprocessable_entity, 'either a person or'],
        [{ file: pdf, person_id: 'unknown' }, :not_found, 'Person not found']
      ].each do |document, status, message|
        post api_documents_path, params: { document: }

        expect(response).to have_http_status status
        expect(response.parsed_body['error']).to include message
      end
      expect(Document.count).to eq 0
    end

    it 'opens a PDF in the browser by a link that expires' do
      FactoryBot.create(:document)

      get api_documents_path
      document = response.parsed_body.sole
      expect(document).to include('name' => 'birth certificate', 'filename' => 'birth certificate.pdf',
                                  'content_type' => 'application/pdf', 'file_size' => '9 Bytes')

      get document['file_url']
      get response.location
      expect(response.headers['Content-Disposition']).to start_with 'inline'
      expect(response.media_type).to eq 'application/pdf'

      travel DocumentDecorator::LINK_LIFETIME + 1.minute
      get document['file_url']
      expect(response).to have_http_status :not_found
    end

    it 'shows one document with its group and whose it is' do
      loose = FactoryBot.create(:document, title: 'Passport', person: arthur)
      group = FactoryBot.create(:document_group, title: 'House', couple:)
      grouped = FactoryBot.create(:document, title: 'Lease', document_group: group)

      get api_document_path(loose.uuid)
      expect(response.parsed_body)
        .to include('id' => loose.uuid, 'name' => 'Passport', 'group' => nil, 'owner' => include('id' => arthur.uuid))

      get api_document_path(grouped.uuid)
      expect(response.parsed_body)
        .to include('group' => { 'id' => group.id, 'title' => 'House' }, 'owner' => include('id' => couple.uuid))

      get api_document_path(loose.id)
      expect(response).to have_http_status :not_found
    end

    it 'sends the file itself for the page of the document' do
      get api_document_file_path(FactoryBot.create(:document).uuid)

      expect(response.body).to eq "%PDF-1.4\n"
      expect(response.media_type).to eq 'application/pdf'
      expect(response.headers['Content-Disposition']).to start_with 'inline'

      table = { io: StringIO.new("name,born\nРоза,1952"), filename: 'children.csv', content_type: 'text/csv' }
      get api_document_file_path(FactoryBot.create(:document, file: table).uuid)

      expect(response.headers['Content-Type']).to eq 'text/plain; charset=utf-8'
    end

    it 'deletes a document' do
      document = FactoryBot.create(:document)

      delete api_document_path(document.uuid)

      expect(response).to have_http_status :no_content
      expect(Document.count).to eq 0
    end
  end

  it 'requires an admin' do
    document = FactoryBot.create(:document)

    [api_documents_path, api_document_path(document.uuid), api_document_file_path(document.uuid)].each do |path|
      get path

      expect(response).to have_http_status :unauthorized
    end
  end
end
