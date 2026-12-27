# frozen_string_literal: true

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
FactoryBot.define do
  factory :document_group do
    title { 'Riverton archive' }
  end
end
