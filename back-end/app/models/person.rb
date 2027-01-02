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
class Person < ApplicationRecord
  self.table_name = :people

  GENDERS = %w[male female].freeze
  UNKNOWN_FIRST_NAME = 'Unknown'
  WEB_URL = URI::DEFAULT_PARSER.make_regexp(%w[http https])
  LINK_LISTS = %i[instagram_urls facebook_urls odnoklassniki_urls].freeze
  DESCENDANT_IDS = <<~SQL.squish.freeze
    WITH RECURSIVE branch(id) AS (
      SELECT :ancestor_id
      UNION
      SELECT children.id FROM branch
      JOIN people AS children ON children.father_id = branch.id OR children.mother_id = branch.id
      UNION
      SELECT links.grandchild_id FROM branch
      JOIN grandparent_links AS links ON links.grandparent_id = branch.id
    )
    SELECT id FROM branch
  SQL

  has_one_attached :avatar
  has_one :face, class_name: 'Person::Face', dependent: :destroy
  has_many :photos, dependent: :nullify
  has_many :albums, dependent: :nullify, inverse_of: :person
  has_many :media_items, dependent: :destroy, inverse_of: :person
  has_many :documents, dependent: :nullify, inverse_of: :person
  has_many :document_groups, dependent: :nullify, inverse_of: :person
  has_many :authors, dependent: :nullify, inverse_of: :person
  has_many :photo_tags, dependent: :delete_all, inverse_of: :person
  has_many :tagged_photos, through: :photo_tags, source: :photo
  has_many :name_tokens, class_name: 'Person::NameToken', dependent: :delete_all
  has_many :possible_ancestor_links, class_name: 'PossibleAncestor', foreign_key: :descendant_id,
           inverse_of: :descendant, dependent: :delete_all
  has_many :possible_descendant_links, class_name: 'PossibleAncestor', foreign_key: :ancestor_id,
           inverse_of: :ancestor, dependent: :delete_all
  has_many :possible_ancestors, through: :possible_ancestor_links, source: :ancestor
  has_many :grandchild_links, class_name: 'GrandparentLink', foreign_key: :grandparent_id,
                              inverse_of: :grandparent, dependent: :delete_all
  has_many :grandparent_links, class_name: 'GrandparentLink', foreign_key: :grandchild_id,
                               inverse_of: :grandchild, dependent: :delete_all
  has_many :godparent_links, dependent: :destroy, inverse_of: :person
  has_many :godchild_links, class_name: 'GodparentLink', foreign_key: :godparent_id,
                            inverse_of: :godparent, dependent: :nullify
  has_many :relative_suggestions, dependent: :delete_all, inverse_of: :person
  has_many :candidate_suggestions, class_name: 'RelativeSuggestion', foreign_key: :candidate_id,
                                   dependent: :delete_all, inverse_of: :candidate

  with_options class_name: 'Person', optional: true do
    belongs_to :father
    belongs_to :mother
  end

  with_options class_name: 'Person', dependent: nil do
    has_many :children_as_father, foreign_key: :father_id, inverse_of: :father
    has_many :children_as_mother, foreign_key: :mother_id, inverse_of: :mother
  end

  with_options class_name: 'Couple', dependent: :nullify do
    has_many :couples_as_man, foreign_key: :man_id, inverse_of: :man
    has_many :couples_as_woman, foreign_key: :woman_id, inverse_of: :woman
  end
  has_many :instagram_candidate_people, dependent: :nullify, inverse_of: :person
  has_many :matched_instagram_candidate_people,
           class_name: 'InstagramCandidatePerson',
           foreign_key: :matched_person_id,
           dependent: :nullify,
           inverse_of: :matched_person

  include AdminAuthorship
  include Trackable

  before_create { self.uuid ||= SecureRandom.uuid }
  before_validation :default_first_name
  before_destroy :keep_godchild_names, prepend: true

  # The tree draws children under their parents' couple, so known parents always have one.
  after_save if: -> { saved_change_to_father_id? || saved_change_to_mother_id? } do
    Couple.of_parents!(father_id, mother_id) if father_id || mother_id
  end
  after_save :index_name_tokens, if: -> { Person::NameToken::FIELDS.any? { |field| saved_change_to_attribute?(field) } }
  after_update :sync_gender_roles, if: -> { saved_change_to_gender? && GENDERS.include?(gender) }

  # A form's "unknown" arrives blank; nil is what the inclusion check allows.
  normalizes :gender, with: ->(gender) { gender.presence }
  normalizes(*LINK_LISTS, with: ->(urls) { Array(urls).map { |url| url.to_s.strip }.compact_blank.uniq })
  validates :gender, inclusion: { in: GENDERS }, allow_nil: true
  # The UI renders these as links, so only web URLs get through (no javascript: and the like).
  validates :telegram_url, format: { with: WEB_URL }, allow_blank: true
  validate :link_lists_are_web_urls, :parents_are_distinct, :parents_are_not_descendants

  # Manual order first, then known start dates; unknown order stays last in creation order.
  # ponytail: dates are free-form strings (partial dates allowed), so they sort as text.
  def couples
    (couples_as_man + couples_as_woman).sort_by do |couple|
      [couple.position_for(self) || Float::INFINITY, couple.start_date.presence || "\u{10FFFF}", couple.id]
    end
  end

  def children
    (children_as_father + children_as_mother).sort_by(&:id)
  end

  def partners
    couples.filter_map { |couple| couple.partner_of(self) }
  end

  def parent_ids
    [father_id, mother_id].compact
  end

  def grandparent_ids
    [father, mother].compact.flat_map(&:parent_ids).uniq
  end

  def descendants
    Person.where("people.id IN (#{DESCENDANT_IDS})", ancestor_id: id).where.not(id: id)
  end

  def deleted?
    deleted_at.present?
  end

  def social_accounts
    LINK_LISTS.flat_map { |list| self[list] }.filter_map { |url| SocialAccount.from_link(url) }
  end

  def display_name
    [first_name, last_name].compact_blank.join(' ').presence || "Person #{id}"
  end

  def godparents_for_api
    links = association(:godparent_links).loaded? ? godparent_links : godparent_links.includes(:godparent)
    links.sort_by(&:id).map(&:as_api)
  end

  # Replaces the list. Each entry is a person in the tree (`person_id` as uuid) or a free-text `name`.
  # Unchanged links stay, so saving the same godparents again does not rewrite the changes feed.
  def replace_godparents!(entries)
    transaction do
      remaining = godparent_links.to_a
      godparent_entries(entries).each do |entry|
        attributes = godparent_attributes(entry)
        match = remaining.find { |link| same_godparent_link?(link, attributes) }
        match ? remaining.delete(match) : godparent_links.create!(attributes)
      end
      remaining.each(&:destroy!)
      godparent_links.reset
    end
  end

  def avatar_checksum
    avatar.blob.checksum if avatar.attached?
  end

  # Saves the face fingerprint of the current photo. Nil when the photo has changed since the
  # client read it, so a stale fingerprint never lands on a new photo.
  def record_face!(checksum:, descriptor:)
    return unless checksum.present? && checksum == avatar_checksum

    (face || build_face).tap { |record| record.update!(avatar_checksum: checksum, descriptor:) }
  end

  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :name_search, lambda { |query, prefix: false, include_deleted: false|
    Person::NameSearch.new(query, prefix:, include_deleted:).people(all)
  }
  scope :full_name_eq, ->(value) { name_search(value, include_deleted: true) }
  scope :with_relatives, lambda {
    avatar = { avatar_attachment: :blob }
    includes(father: avatar, mother: avatar, children_as_father: avatar, children_as_mother: avatar,
             couples_as_man: { woman: avatar }, couples_as_woman: { man: avatar })
  }
  scope :with_instagram, -> { where.not(arel_table[:instagram_urls].eq(Arel::Nodes.build_quoted('[]'))) }
  scope :without_instagram, -> { where(arel_table[:instagram_urls].eq(Arel::Nodes.build_quoted('[]'))) }
  scope :with_social_accounts, lambda {
    where(LINK_LISTS.map { |list| arel_table[list].not_eq(Arel::Nodes.build_quoted('[]')) }.reduce(:or))
  }
  scope :with_facebook, -> { where.not(arel_table[:facebook_urls].eq(Arel::Nodes.build_quoted('[]'))) }

  ransacker :instagram_urls, type: :string do
    arel_table[:instagram_urls]
  end

  def self.ransackable_scopes(_auth_object = nil)
    [:full_name_eq]
  end

  def self.by_facebook_id
    with_facebook.select(:id, :uuid, :first_name, :last_name, :facebook_urls).each_with_object({}) do |person, people|
      person.facebook_urls.filter_map { |url| Facebook::Profile.id_for(url) }.each { |id| people[id] ||= person }
    end
  end

  def self.by_social_account
    people = with_social_accounts.select(:id, :uuid, :first_name, :last_name, *LINK_LISTS)
    people.each_with_object({}) do |person, owners|
      person.social_accounts.each { |account| owners[account.key] ||= person }
    end
  end

  def self.instagram_usernames
    with_instagram.pluck(:instagram_urls).flatten.filter_map { |url| Instagram::Profile.username_for(url) }.to_set
  end

  private

  def activity_person_id = (id unless destroyed?)

  def activity_action(changes)
    return 'updated' unless changes.key?('deleted_at')

    deleted_at ? 'deleted' : 'restored'
  end

  def activity_changes
    changes = super
    changes['avatar'] = [nil, 'new photo'] if attachment_changes.key?('avatar')
    changes
  end

  def godparent_entries(entries)
    return [] if entries.blank?
    return entries unless entries.respond_to?(:to_h) && !entries.is_a?(Array)

    hash = entries.to_h
    hash.keys.all? { |key| key.to_s.match?(/\A\d+\z/) } ? hash.values : [hash]
  end

  def godparent_attributes(entry)
    entry = entry.to_h.symbolize_keys
    godparent = Person.find_by!(uuid: entry[:person_id]) if entry[:person_id].present?
    { godparent:, name: entry[:name].presence || godparent&.display_name }
  end

  def same_godparent_link?(link, attributes)
    if attributes[:godparent]
      link.godparent_id == attributes[:godparent].id
    else
      link.godparent_id.nil? && link.name == attributes[:name].to_s.squish.presence
    end
  end

  # Hard delete nullifies godparent_id. Keep the name, and drop the link when that name is already stored.
  def keep_godchild_names
    godchild_links.find_each do |link|
      name = link.name.presence || display_name
      taken = GodparentLink.where(person_id: link.person_id, godparent_id: nil, name:).where.not(id: link.id)
      taken.exists? ? link.destroy! : link.update_columns(godparent_id: nil, name:, updated_at: Time.current)
    end
  end

  def default_first_name
    self.first_name = UNKNOWN_FIRST_NAME if first_name.blank?
  end

  def index_name_tokens
    name_tokens.where(field: Person::NameToken::FIELDS).delete_all
    name_tokens.create!(Person::NameToken.rows_for(self))
  end

  def sync_gender_roles
    source_role = gender == 'female' ? 'man' : 'woman'
    source_couple_field = :"#{source_role}_id"
    Couple.where(source_couple_field => id).find_each do |couple|
      couple.update!(man_id: couple.woman_id, woman_id: couple.man_id,
                     man_position: couple.woman_position, woman_position: couple.man_position)
    end

    source_field, target_field = gender == 'female' ? %i[father_id mother_id] : %i[mother_id father_id]
    Person.where(source_field => id).find_each do |child|
      child.update_columns(source_field => child[target_field], target_field => id,
                           updated_at: Time.current, edited_by_id: Current.admin_user&.id || child.edited_by_id)
    end
  end

  def link_lists_are_web_urls
    LINK_LISTS.each { |field| errors.add(field, :invalid) unless public_send(field).all? { |url| url.match?(WEB_URL) } }
  end

  def parents_are_distinct
    errors.add(:mother, 'cannot be the same person as the father.') if father_id && father_id == mother_id
  end

  def parents_are_not_descendants
    return unless persisted? && (father_id_changed? || mother_id_changed?)

    parents = parent_ids
    if parents.include?(id) || descendants.exists?(id: parents)
      errors.add(:base, 'A person cannot be their own ancestor.')
    elsif grandparent_links.exists?(grandparent_id: parents)
      errors.add(:base, 'A grandparent cannot also be a direct parent.')
    end
  end
end
