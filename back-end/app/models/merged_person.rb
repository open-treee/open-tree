# frozen_string_literal: true

# == Schema Information
#
# Table name: merged_people
#
#  id                      :integer          not null, primary key
#  person_attributes       :json             not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  merge_ambiguous_item_id :bigint
#  merged_into_id          :bigint
#  original_person_id      :bigint           not null
#
# Indexes
#
#  index_merged_people_on_merge_ambiguous_item_id  (merge_ambiguous_item_id)
#  index_merged_people_on_merged_into_id           (merged_into_id)
#
# Foreign Keys
#
#  merge_ambiguous_item_id  (merge_ambiguous_item_id => merge_ambiguous_items.id) ON DELETE => nullify
#  merged_into_id           (merged_into_id => people.id) ON DELETE => nullify
#
class MergedPerson < ApplicationRecord
  AVATAR_PREVIEW_SIZE = 80

  has_one_attached :avatar

  belongs_to :merge_ambiguous_item, optional: true
  belongs_to :merged_into, class_name: 'Person', optional: true

  def display_name
    person_attributes.values_at('first_name', 'last_name').compact_blank.join(' ').presence ||
      "Merged person #{original_person_id}"
  end
end
