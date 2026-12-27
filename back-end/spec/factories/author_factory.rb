# frozen_string_literal: true

# == Schema Information
#
# Table name: authors
#
#  id          :integer          not null, primary key
#  first_name  :string           not null
#  last_name   :string           not null
#  profile_key :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  person_id   :integer
#
# Indexes
#
#  index_authors_on_person_id    (person_id)
#  index_authors_on_profile_key  (profile_key) UNIQUE
#
# Foreign Keys
#
#  person_id  (person_id => people.id) ON DELETE => nullify
#
FactoryBot.define do
  factory :author do
    first_name { 'Leonid' }
    last_name { 'Gromov' }
    profile_key { 'https://www.facebook.com/leonid.gromov' }
  end
end
