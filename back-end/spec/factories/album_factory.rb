# == Schema Information
#
# Table name: albums
#
#  id           :integer          not null, primary key
#  facebook_url :string
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  person_id    :integer
#
# Indexes
#
#  index_albums_on_person_id_and_facebook_url  (person_id,facebook_url) UNIQUE
#
# Foreign Keys
#
#  person_id  (person_id => people.id) ON DELETE => nullify
#
FactoryBot.define do
  factory :album do
    title { 'Family album' }
  end
end
