# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API document search' do
  include Devise::Test::IntegrationHelpers

  def found(query)
    get api_document_search_path(q: query)
    response.parsed_body
  end

  context 'when signed in' do
    before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

    it 'finds groups and documents by every word of the query in the title and the description' do
      arthur = FactoryBot.create(:person, first_name: 'Arthur', last_name: 'Maple')
      archive = FactoryBot.create(:document_group, title: 'Зелёный архив', person: arthur)
      lease = FactoryBot.create(:document, document_group: archive, title: 'Договор',
                                           description: "Дом 100%\nв Зелёном переулке")
      FactoryBot.create(:document, title: 'Зелёный лист')
      FactoryBot.create(:document, person: arthur)

      expect(found('ЗЕЛЕН').pluck('name')).to eq ['Зелёный архив', 'Зелёный лист', 'Договор']
      expect(found('архив').sole)
        .to include('kind' => 'group', 'id' => archive.id, 'owner' => include('name' => 'Arthur Maple'))
      expect(found(' переулк  договор ').sole)
        .to include('kind' => 'document', 'id' => lease.uuid, 'group' => include('title' => 'Зелёный архив'))
      expect(found('100%').pluck('name')).to eq %w[Договор]
      expect(found('договор лист')).to be_empty
      expect(found('certificate')).to be_empty
      expect(found('arthur')).to be_empty
    end
  end

  it 'requires an admin' do
    get api_document_search_path(q: 'lease')

    expect(response).to have_http_status :unauthorized
  end
end
