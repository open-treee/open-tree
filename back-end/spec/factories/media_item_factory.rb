# frozen_string_literal: true

# == Schema Information
#
# Table name: media_items
#
#  id         :integer          not null, primary key
#  body       :text
#  kind       :string           not null
#  title      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  person_id  :integer          not null
#
# Indexes
#
#  index_media_items_on_person_id  (person_id)
#
# Foreign Keys
#
#  person_id  (person_id => people.id)
#
FactoryBot.define do
  factory :media_item, class: 'MediaItem::Text' do
    person
    body { 'Grandfather built this house himself.' }

    factory :audio_item, class: 'MediaItem::Audio' do
      body { nil }
      file { Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/voice.mp3'), 'audio/mpeg') }
    end

    factory :document_item, class: 'MediaItem::Document' do
      body { nil }
      file { { io: StringIO.new("%PDF-1.4\n"), filename: 'birth certificate.pdf', content_type: 'application/pdf' } }
    end

    factory :video_item, class: 'MediaItem::Video' do
      body { nil }
      file { Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/clip.mp4'), 'video/mp4') }
    end
  end
end
