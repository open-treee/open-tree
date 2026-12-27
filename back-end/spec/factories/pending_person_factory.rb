# == Schema Information
#
# Table name: pending_people
#
#  id            :integer          not null, primary key
#  first_name    :string
#  gender        :string
#  instagram_url :string           not null
#  last_name     :string           not null
#  rejected_at   :datetime
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_pending_people_on_instagram_url  (instagram_url) UNIQUE
#
FactoryBot.define do
  factory :pending_person do
    first_name { 'Иван' }
    last_name { 'Йорданов' }
    gender { 'male' }
    sequence(:instagram_url) { |n| "https://www.instagram.com/candidate_#{n}/" }
  end
end
