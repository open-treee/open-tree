# frozen_string_literal: true

# == Schema Information
#
# Table name: person_faces
#
#  id              :integer          not null, primary key
#  avatar_checksum :string           not null
#  descriptor      :json
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  person_id       :integer          not null
#
# Indexes
#
#  index_person_faces_on_person_id  (person_id) UNIQUE
#
# Foreign Keys
#
#  person_id  (person_id => people.id) ON DELETE => cascade
#
class Person < ApplicationRecord
  class Face < ApplicationRecord
    self.table_name = :person_faces

    belongs_to :person

    DESCRIPTOR_SIZE = 128

    validates :avatar_checksum, presence: true
    validate :descriptor_is_a_face_fingerprint

    def current?
      person.avatar_checksum == avatar_checksum
    end

    private

    def descriptor_is_a_face_fingerprint
      return if descriptor.nil?
      return if descriptor.is_a?(Array) && descriptor.size == DESCRIPTOR_SIZE && descriptor.all?(Numeric)

      errors.add(:descriptor, "must be #{DESCRIPTOR_SIZE} numbers.")
    end
  end
end
