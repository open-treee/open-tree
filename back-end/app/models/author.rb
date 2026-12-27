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
class Author < ApplicationRecord
  belongs_to :person, optional: true, inverse_of: :authors
  has_one_attached :avatar
  has_many :photo_comments, dependent: :restrict_with_error
  has_many :photo_likes, dependent: :restrict_with_error

  normalizes :first_name, :last_name, with: ->(name) { name.squish }
  validates :first_name, presence: true, unless: :person
  validates :last_name, presence: true, unless: -> { person || profile_key? }

  def self.for_person(person)
    find_or_initialize_by(person:) do |author|
      author.assign_attributes(first_name: person.first_name.to_s, last_name: person.last_name.to_s)
    end
  end

  def display_name
    return person.display_name if person

    [first_name, last_name].compact_blank.join(' ')
  end

  def picture = person ? person.avatar : avatar

  def account = SocialAccount.from_link(profile_key)

  def suggested_person
    names = tree_names || { first_name:, last_name: }
    { **names, gender: Person::GenderGuess.call(**names)[:gender], query: tree_query(**names) }
  end

  private

  def tree_names
    return if display_name.match?(Person::NameFromUsername::CYRILLIC)

    Person::NameFromUsername.call(display_name)&.then { |names| names if names.values.all? }
  end

  def tree_query(first_name:, last_name:)
    full_name = [first_name, last_name].compact_blank.join(' ')
    return full_name if last_name.blank? || Person.not_deleted.name_search(full_name, prefix: true).exists?

    last_name
  end
end
