# frozen_string_literal: true

# == Schema Information
#
# Table name: people
#
#  id                 :integer          not null, primary key
#  adopted            :boolean          default(FALSE), not null
#  baptism_date       :string
#  baptism_place      :string
#  birth_date         :string
#  birth_place        :string
#  city               :string
#  deceased           :boolean          default(FALSE), not null
#  deleted_at         :datetime
#  end_date           :string
#  facebook_urls      :json             not null
#  first_name         :string
#  gender             :string
#  instagram_urls     :json             not null
#  last_name          :string
#  maiden_name        :string
#  odnoklassniki_urls :json             not null
#  phone              :string
#  telegram_url       :string
#  third_name         :string
#  uuid               :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  created_by_id      :bigint
#  edited_by_id       :bigint
#  father_id          :bigint
#  mother_id          :bigint
#
# Indexes
#
#  index_people_on_father_id  (father_id)
#  index_people_on_mother_id  (mother_id)
#  index_people_on_uuid       (uuid) UNIQUE
#
# Foreign Keys
#
#  created_by_id  (created_by_id => admin_users.id)
#  edited_by_id   (edited_by_id => admin_users.id)
#  father_id      (father_id => people.id) ON DELETE => nullify
#  mother_id      (mother_id => people.id) ON DELETE => nullify
#
FactoryBot.define do
  factory :person, class: 'Person' do
    sequence(:first_name) { |n| "Person#{n}" }
  end
end
