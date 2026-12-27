# == Schema Information
#
# Table name: possible_ancestors
#
#  id            :integer          not null, primary key
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  ancestor_id   :integer          not null
#  descendant_id :integer          not null
#
# Indexes
#
#  index_possible_ancestors_on_ancestor_id                    (ancestor_id)
#  index_possible_ancestors_on_descendant_id_and_ancestor_id  (descendant_id,ancestor_id) UNIQUE
#
# Foreign Keys
#
#  ancestor_id    (ancestor_id => people.id) ON DELETE => cascade
#  descendant_id  (descendant_id => people.id) ON DELETE => cascade
#
class PossibleAncestor < ApplicationRecord
  belongs_to :descendant, class_name: 'Person', inverse_of: :possible_ancestor_links
  belongs_to :ancestor, class_name: 'Person', inverse_of: :possible_descendant_links

  validates :ancestor_id, uniqueness: { scope: :descendant_id }
end
