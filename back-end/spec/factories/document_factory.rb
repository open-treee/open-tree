# frozen_string_literal: true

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
FactoryBot.define do
  factory :document do
    file { { io: StringIO.new("%PDF-1.4\n"), filename: 'birth certificate.pdf', content_type: 'application/pdf' } }
  end
end
