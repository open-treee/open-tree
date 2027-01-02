# frozen_string_literal: true

require 'open-uri'

# One Person per INDI, one Couple per FAM, then parents from each FAM's children, so a person in
# several families stays one person and the order of records in the file does not matter.
class GedcomImporter
  def self.import!(file)
    new(file).import!
  end

  def initialize(file)
    content = file.respond_to?(:read) ? file.read : file.to_s
    parsed = GedcomParser.parse(content.dup.force_encoding(Encoding::UTF_8).scrub)
    @people = parsed[:people]
    @families = parsed[:families]
  end

  # Returns the ids of the created couples.
  def import!
    persons, couples = Person.transaction do
      persons = @people.transform_values { |person| Person.create!(person_attributes(person)) }
      link_godparents(persons)
      [persons, create_couples(persons).tap { link_parents(persons) }]
    end
    @people.each { |id, person| self.class.attach_avatar(persons[id], person.photo_url) }
    couples.map(&:id)
  end

  def self.attach_avatar(person, url)
    return if url.blank? || person.avatar.attached?

    url = url.to_s.strip
    download_avatar(person.avatar, url)
  rescue StandardError => e
    Rails.logger.warn("GEDCOM avatar attach failed for #{url}: #{e.message}")
  end

  def self.download_avatar(attachment, url)
    uri = URI.parse(url)
    return unless uri.is_a?(URI::HTTP)

    filename = File.basename(uri.path.presence || 'avatar')
    uri.open(open_timeout: 5, read_timeout: 10) do |file|
      attachment.attach(
        io: file,
        filename: filename,
        content_type: file.respond_to?(:content_type) ? file.content_type : nil
      )
    end
  end

  private_class_method :download_avatar

  private

  def person_attributes(person)
    {
      first_name: person.first_name.presence || ('Unknown' if person.last_name.blank?),
      last_name: person.last_name,
      gender: { 'M' => 'male', 'F' => 'female' }[person.sex.to_s.strip.upcase],
      birth_date: person.birth_date,
      end_date: person.death_date,
      baptism_date: person.baptism_date,
      baptism_place: person.baptism_place
    }
  end

  def link_godparents(persons)
    @people.each do |id, person|
      child = persons[id]
      Array(person.godparent_ids).each do |godparent_id|
        godparent = persons[godparent_id]
        child.godparent_links.create!(godparent:, name: godparent.display_name) if godparent && godparent != child
      end
      Array(person.godparent_names).each do |name|
        child.godparent_links.find_or_create_by!(godparent: nil, name:)
      end
    end
  end

  # A FAM is a couple even with one spouse; someone in no FAM as a spouse gets a couple of their
  # own, because the current tree shows people only through couples.
  def create_couples(persons)
    couples = @families.values.filter_map do |family|
      man, woman = persons.values_at(family.husband_id, family.wife_id)
      Couple.create!(man:, woman:, start_date: family.start_date, end_date: family.end_date) if man || woman
    end
    couples + single_couples(persons)
  end

  def single_couples(persons)
    spouse_ids = @families.values.flat_map { |family| [family.husband_id, family.wife_id] }
    persons.except(*spouse_ids).values.map do |person|
      Couple.create!((person.gender == 'female' ? :woman : :man) => person)
    end
  end

  def link_parents(persons)
    @people.each do |id, person|
      family = @families[person.parent_family_id]
      next unless family

      persons[id].update!(father: persons[family.husband_id], mother: persons[family.wife_id])
    end
  end
end
