# frozen_string_literal: true

# == Schema Information
#
# Table name: couples
#
#  id             :integer          not null, primary key
#  end_date       :string
#  man_position   :integer
#  start_date     :string
#  uuid           :string           not null
#  woman_position :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  created_by_id  :bigint
#  edited_by_id   :bigint
#  man_id         :bigint
#  woman_id       :bigint
#
# Indexes
#
#  index_couples_on_man_id_and_woman_id  (man_id,woman_id) UNIQUE
#  index_couples_on_uuid                 (uuid) UNIQUE
#  index_couples_on_woman_id             (woman_id)
#
# Foreign Keys
#
#  created_by_id  (created_by_id => admin_users.id)
#  edited_by_id   (edited_by_id => admin_users.id)
#  man_id         (man_id => people.id) ON DELETE => nullify
#  woman_id       (woman_id => people.id) ON DELETE => nullify
#
FactoryBot.define do
  factory :couple, class: 'Couple' do
    man { association :person, gender: 'male' }
    woman { association :person, gender: 'female' }
  end
end
