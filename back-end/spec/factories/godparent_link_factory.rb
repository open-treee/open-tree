# frozen_string_literal: true

# == Schema Information
#
# Table name: godparent_links
#
#  id           :integer          not null, primary key
#  name         :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  godparent_id :integer
#  person_id    :integer          not null
#
# Indexes
#
#  index_godparent_links_on_godparent_id          (godparent_id)
#  index_godparent_links_on_person_and_godparent  (person_id,godparent_id) UNIQUE WHERE godparent_id IS NOT NULL
#  index_godparent_links_on_person_and_name       (person_id,name) UNIQUE WHERE godparent_id IS NULL
#  index_godparent_links_on_person_id             (person_id)
#
# Foreign Keys
#
#  godparent_id  (godparent_id => people.id) ON DELETE => nullify
#  person_id     (person_id => people.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :godparent_link do
    person
    sequence(:name) { |n| "Godparent #{n}" }
  end
end
