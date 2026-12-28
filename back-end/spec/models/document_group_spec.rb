# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: document_groups
#
#  id          :integer          not null, primary key
#  description :text
#  title       :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  couple_id   :integer
#  person_id   :integer
#
# Indexes
#
#  index_document_groups_on_couple_id  (couple_id)
#  index_document_groups_on_person_id  (person_id)
#
# Foreign Keys
#
#  couple_id  (couple_id => couples.id) ON DELETE => nullify
#  person_id  (person_id => people.id) ON DELETE => nullify
#
RSpec.describe DocumentGroup do
  let(:couple) { FactoryBot.create(:couple) }
  let(:group) { FactoryBot.create(:document_group, couple:) }
  let!(:document) { FactoryBot.create(:document, document_group: group) }

  it 'belongs to a person, a family or no one, but not to both' do
    person = FactoryBot.create(:person)

    expect([{}, { person: }, { couple: }].map { |owner| FactoryBot.build(:document_group, **owner) }).to all(be_valid)
    expect(FactoryBot.build(:document_group, person:, couple:)).not_to be_valid
  end

  it 'is the only owner of its documents' do
    expect(document.owner_person_id).to eq couple.man_id
    expect(document.update(couple:)).to be false
  end

  it 'is one entry in the changes feed, without an entry for each new document' do
    expect(Activity.where(subject_type: %w[DocumentGroup Document]).sole)
      .to have_attributes(subject_name: 'Riverton archive', action: 'created', person: couple.man)

    document.update!(title: 'Lease')
    document.destroy!
    expect(Activity.where(subject_type: 'Document').order(:id).pluck(:action)).to eq %w[updated deleted]
  end

  it 'leaves its documents to its family when it is deleted without them' do
    group.destroy_keeping_documents!

    expect(described_class.count).to eq 0
    expect(document.reload).to have_attributes(couple:, person: nil, document_group: nil)
  end

  it 'can be deleted together with its documents' do
    other = FactoryBot.create(:document)

    group.destroy_with_documents!

    expect(Document.all).to eq [other]
  end

  it 'stays without a link when its family is deleted permanently' do
    couple.destroy!

    expect(group.reload).to have_attributes(couple: nil, documents: [document])
  end
end
