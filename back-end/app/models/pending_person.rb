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
class PendingPerson < ApplicationRecord
  has_one_attached :avatar

  normalizes :instagram_url, with: ->(url) { Instagram::Profile.url_for(Instagram::Profile.username_for(url)) }
  normalizes :first_name, :last_name, with: ->(name) { name.squish.presence }
  normalizes :gender, with: ->(gender) { gender.presence }
  validates :instagram_url, :last_name, presence: true
  validates :instagram_url, uniqueness: true
  validates :gender, inclusion: { in: Person::GENDERS }, allow_nil: true
  validates :first_name, :gender, presence: true, on: :approval

  scope :awaiting_review, -> { where(rejected_at: nil) }

  def approve!(gender: nil)
    self.class.transaction do
      candidate = self.class.awaiting_review.lock.find_by(id:)
      next unless candidate

      candidate.gender = gender if gender
      candidate.add_to_tree!
    end
  end

  def reject!
    self.class.transaction do
      candidate = self.class.awaiting_review.lock.find_by(id:)
      next unless candidate

      candidate.update!(rejected_at: Time.current)
      candidate.avatar_attachment&.destroy!
      true
    end
  end

  def assign_to!(person_uuid:)
    self.class.transaction do
      candidate = self.class.awaiting_review.lock.find(id)
      person = Person.not_deleted.lock.find_by(uuid: person_uuid)
      raise Person::AssignInstagram::Error, 'This person is no longer in the family tree.' unless person

      Person::AssignInstagram.call(person:, username: candidate.instagram_url)
      candidate.destroy!
    end
  end

  protected

  def add_to_tree!
    username = Instagram::Profile.username_for(instagram_url)
    if Person.instagram_usernames.include?(username)
      destroy!
      return
    end

    validate!(:approval)
    Person::Create.call(first_name:, last_name:, gender:, instagram_urls: [instagram_url]).tap do |person|
      transfer_avatar(person)
      destroy!
    end
  end

  private

  def transfer_avatar(person)
    return unless avatar.attached?

    person.avatar.attach(avatar.blob)
    avatar.detach
  end
end
