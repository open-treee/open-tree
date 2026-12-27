# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: documents
#
#  id                :integer          not null, primary key
#  description       :text
#  folder            :string
#  title             :string
#  uuid              :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  couple_id         :integer
#  document_group_id :integer
#  person_id         :integer
#
# Indexes
#
#  index_documents_on_couple_id          (couple_id)
#  index_documents_on_document_group_id  (document_group_id)
#  index_documents_on_person_id          (person_id)
#  index_documents_on_uuid               (uuid) UNIQUE
#
# Foreign Keys
#
#  couple_id          (couple_id => couples.id) ON DELETE => nullify
#  document_group_id  (document_group_id => document_groups.id) ON DELETE => nullify
#  person_id          (person_id => people.id) ON DELETE => nullify
#
RSpec.describe Document do
  def document(filename, body = 'Issued in 1952', content_type: 'application/octet-stream')
    described_class.new(file: { io: StringIO.new(body), filename:, content_type: })
  end

  def office_file(part)
    Zip::OutputStream.write_buffer do |zip|
      ['[Content_Types].xml', part].each { |name| zip.put_next_entry(name) }
    end.string
  end

  let(:ole_file) { "\xD0\xCF\x11\xE0\xA1\xB1\x1A\xE1".b.ljust(1.kilobyte, "\0") }

  it 'can be a PDF, a photo, a text, a table or a Word file' do
    documents = [
      document('birth.pdf', "%PDF-1.4\n"),
      document('passport.jpg', Rails.root.join('spec/fixtures/avatar.jpg').binread),
      document('letter.txt'), document('children.csv', "name,born\nRose,1952"),
      document('letter.doc', ole_file), document('letter.docx', office_file('word/document.xml')),
      document('children.xls', ole_file), document('children.xlsx', office_file('xl/workbook.xml'))
    ]

    expect(documents).to all(be_valid)
  end

  it 'can be a Word or Excel file with a password' do
    expect([document('letter.docx', ole_file), document('children.xlsx', ole_file)]).to all(be_valid)
  end

  it 'cannot be a web page or a program, whatever its name' do
    page = document('letter.txt', '<html><script>alert(1)</script></html>')
    program = document('birth.pdf', "MZ\x90\0".b)

    [page, program].each do |item|
      expect(item).not_to be_valid
      expect(item.errors.full_messages).to eq ['File must be a PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word file']
    end
  end

  it 'belongs to a person, a family or no one, but not to both' do
    person = FactoryBot.create(:person)
    couple = FactoryBot.create(:couple)

    expect([{}, { person: }, { couple: }].map { |owner| FactoryBot.build(:document, **owner) }).to all(be_valid)
    expect(FactoryBot.build(:document, person:, couple:)).not_to be_valid
  end

  it 'appears in the history of its person or family' do
    person = FactoryBot.create(:person)
    couple = FactoryBot.create(:couple)
    owners = [{ person: }, { couple: }, {}]

    owners.each { |owner| FactoryBot.create(:document, title: 'Certificate', **owner) }

    entries = Activity.where(subject_type: 'Document').order(:id)
    expect(entries.map(&:subject_name)).to all eq('Certificate')
    expect(entries.map(&:person)).to eq [person, couple.man, nil]
  end

  it 'stays without a link when its person or family is deleted permanently' do
    person = FactoryBot.create(:person)
    couple = FactoryBot.create(:couple)
    documents = [FactoryBot.create(:document, person:), FactoryBot.create(:document, couple:)]

    [person, couple].each(&:destroy!)

    expect(documents.map(&:reload)).to all have_attributes(person: nil, couple: nil)
  end
end
