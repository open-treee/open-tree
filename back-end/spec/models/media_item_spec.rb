# frozen_string_literal: true

require 'rails_helper'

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
RSpec.describe MediaItem do
  let(:person) { FactoryBot.create(:person) }

  def upload(name, content_type)
    Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures', name), content_type)
  end

  it 'builds the kind of media it is asked for' do
    items = [
      person.media_items.create!(kind: 'text', body: 'Memories'),
      person.media_items.create!(kind: 'audio', file: upload('voice.mp3', 'audio/mpeg')),
      person.media_items.create!(kind: 'video', file: upload('clip.mp4', 'video/mp4'))
    ]

    expect(described_class.find(items.map(&:id)).map(&:class))
      .to eq [MediaItem::Text, MediaItem::Audio, MediaItem::Video]
    expect(items.map(&:display_name)).to eq %w[Memories voice clip]
  end

  it 'needs a known kind' do
    expect { person.media_items.new(kind: 'recording') }.to raise_error(ActiveRecord::SubclassNotFound)
    expect(person.media_items.new(body: 'Memories')).not_to be_valid
  end

  it 'needs words in a text and a file in a recording' do
    expect(FactoryBot.build(:media_item, body: ' ')).not_to be_valid
    expect(FactoryBot.build(:media_item, file: upload('voice.mp3', 'audio/mpeg'))).not_to be_valid
    expect(FactoryBot.build(:audio_item, file: nil)).not_to be_valid
  end

  it 'reads the format from the file itself, whatever the browser says' do
    video = FactoryBot.build(:video_item, file: upload('avatar.jpg', 'video/mp4'))

    expect(video).not_to be_valid
    expect(video.errors.full_messages).to eq ['File must be an MP4, MOV or WebM video']
  end

  describe 'a document' do
    def document(filename, body = 'Issued in 1952', content_type: 'application/octet-stream')
      person.media_items.new(kind: 'document', file: { io: StringIO.new(body), filename:, content_type: })
    end

    def office_file(part)
      Zip::OutputStream.write_buffer do |zip|
        ['[Content_Types].xml', part].each { |name| zip.put_next_entry(name) }
      end.string
    end

    let(:old_office_file) { "\xD0\xCF\x11\xE0\xA1\xB1\x1A\xE1".b.ljust(1.kilobyte, "\0") }

    it 'can be a PDF, a photo, a text, a table or a Word file' do
      items = [
        document('birth.pdf', "%PDF-1.4\n"),
        document('passport.jpg', Rails.root.join('spec/fixtures/avatar.jpg').binread),
        document('letter.txt'), document('children.csv', "name,born\nRose,1952"),
        document('letter.doc', old_office_file), document('letter.docx', office_file('word/document.xml')),
        document('children.xls', old_office_file), document('children.xlsx', office_file('xl/workbook.xml'))
      ]

      expect(items).to all(be_valid)
    end

    it 'cannot be a web page or a program, whatever its name' do
      page = document('letter.txt', '<html><script>alert(1)</script></html>')
      program = document('birth.pdf', "MZ\x90\0".b)

      [page, program].each do |item|
        expect(item).not_to be_valid
        expect(item.errors.full_messages).to eq ['File must be a PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word file']
      end
    end
  end

  it 'refuses a file over the size limit' do
    stub_const('MediaItem::Upload::MAX_FILE_SIZE', 1.kilobyte)
    audio = FactoryBot.build(:audio_item)

    expect(audio).not_to be_valid
    expect(audio.errors.full_messages).to eq ['File must not be larger than 1 KB']
  end

  it 'appears in the history of its person' do
    video = FactoryBot.create(:video_item, person:, title: 'Wedding')

    expect(Activity.last).to have_attributes(subject_type: 'MediaItem', subject_id: video.id, action: 'created',
                                             subject_name: 'Wedding', person:)
  end

  it 'goes with a permanently deleted person' do
    video = FactoryBot.create(:video_item, person:)

    person.destroy!

    expect(described_class.exists?(video.id)).to be false
  end
end
