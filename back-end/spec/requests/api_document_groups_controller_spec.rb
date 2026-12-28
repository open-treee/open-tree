# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API document groups' do
  include Devise::Test::IntegrationHelpers

  let(:arthur) { FactoryBot.create(:person, first_name: 'Arthur', last_name: 'Maple', gender: 'male') }
  let(:couple) { FactoryBot.create(:couple, man: arthur) }

  def pdf(body = 'Lease', name: 'scan.pdf')
    Rack::Test::UploadedFile.new(StringIO.new("%PDF-1.4\n#{body}"), 'application/pdf', original_filename: name)
  end

  def titles = response.parsed_body.pluck('title')

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'lists all groups, those of a person with their families, or those of a family' do
      FactoryBot.create(:document_group, title: 'School', person: arthur)
      FactoryBot.create(:document_group, title: 'House', couple:)
      archive = FactoryBot.create(:document_group, title: 'Archive')
      FactoryBot.create(:document, title: 'Old map', folder: 'Archive/Maps', document_group: archive)

      get api_document_groups_path
      expect(titles).to eq %w[Archive House School]
      expect(response.parsed_body.map { |group| group.dig('owner', 'kind') }).to eq [nil, 'family', 'person']
      expect(response.parsed_body.first['documents'].sole).to include('name' => 'Old map', 'folder' => 'Archive/Maps')

      get api_document_groups_path(person_id: arthur.uuid)
      expect(titles).to eq %w[House School]

      get api_document_groups_path(couple_id: couple.uuid)
      expect(titles).to eq %w[House]
    end

    it 'adds a group and the files of its folder, each file once' do
      document_group = { title: ' Archive ', person_id: '', couple_id: couple.uuid }
      post api_document_groups_path, params: { document_group: }
      expect(response).to have_http_status :created
      group = DocumentGroup.sole
      expect(group).to have_attributes(title: 'Archive', couple:, person: nil)

      uploads = [[pdf, 'Archive'], [pdf, 'Archive/1975'], [pdf('Letter'), 'Archive'],
                 [pdf(name: 'copy.pdf'), 'Archive'], [pdf, 'Archive']]
      statuses = uploads.map do |file, folder|
        post api_document_group_documents_path(group), params: { document: { file:, folder: } }
      end

      expect(statuses).to eq [201, 201, 201, 201, 200]
      expect(group.documents.order(:id).pluck(:folder)).to eq %w[Archive Archive/1975 Archive Archive]

      get api_documents_path
      expect(response.parsed_body).to be_empty
    end

    it 'explains what is wrong with a group or its file' do
      post api_document_groups_path, params: { document_group: { title: ' ' } }
      expect(response).to have_http_status :unprocessable_entity
      expect(response.parsed_body['error']).to eq "Title can't be blank"

      page = Rack::Test::UploadedFile.new(StringIO.new('<html></html>'), 'text/plain', original_filename: 'page.txt')
      group = FactoryBot.create(:document_group)
      post api_document_group_documents_path(group), params: { document: { file: page } }
      expect(response).to have_http_status :unprocessable_entity
      expect(response.parsed_body['error']).to start_with 'File must be'

      post api_document_group_documents_path(0), params: { document: { file: pdf } }
      expect(response).to have_http_status :not_found
    end

    it 'renames a group and moves it to another owner' do
      group = FactoryBot.create(:document_group, couple:)

      document_group = { title: 'Letters', person_id: arthur.uuid, couple_id: '' }
      patch api_document_group_path(group), params: { document_group: }

      expect(group.reload).to have_attributes(title: 'Letters', person: arthur, couple: nil)
    end

    it 'deletes a group and keeps its documents unless told otherwise' do
      kept, deleted = Array.new(2) { FactoryBot.create(:document, document_group: FactoryBot.create(:document_group)) }

      delete api_document_group_path(kept.document_group)
      delete api_document_group_path(deleted.document_group, with_documents: true)

      expect(DocumentGroup.count).to eq 0
      expect(Document.all).to eq [kept]
    end
  end

  it 'requires an admin' do
    get api_document_groups_path

    expect(response).to have_http_status :unauthorized
  end
end
