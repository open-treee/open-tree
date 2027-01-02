# frozen_string_literal: true

# Exports the root couple's people and their descendants: one INDI per person, one FAM per pair of
# parents or partners. A person's families follow their own couple order; dates are written only
# when known, so a manual order is never presented as chronology.
class GedcomExporter
  def initialize(root_couple)
    @root_couple = root_couple
  end

  def to_gedcom
    collect
    lines = ['0 HEAD', '1 SOUR Open Tree', '1 GEDC', '2 VERS 5.5.1', '1 CHAR UTF-8']
    @people.each_key { |person| lines.concat(individual_lines(person)) }
    @families.each { |key, family| lines.concat(family_lines(key, family)) }
    (lines << '0 TRLR').join("\n")
  end

  private

  # Natives are the root partners and their descendants; their partners are exported too, without
  # the partners' other families.
  # ponytail: a couple of queries per person; preload when exports get big enough to notice.
  def collect
    @people = {}
    @families = {}
    natives = Set.new
    queue = [@root_couple.man, @root_couple.woman].compact
    while (person = queue.shift)
      next unless natives.add?(person.id)

      add_person(person)
      queue.concat(families_of(person).flat_map { |key, _| children(key) })
    end
    preload_godparents(@people.keys)
    @people.keys.each do |person|
      person.godparent_links.each { |link| @people[link.godparent] ||= nil if link.godparent }
    end
    preload_godparents(@people.keys)
    number
  end

  def number
    @people.each_key.with_index(1) { |person, index| @people[person] = "I#{index}" }
    @families.each_value.with_index(1) { |family, index| family[:id] = "F#{index}" }
  end

  def add_person(person)
    @people[person] ||= nil
    families_of(person).each do |key, couple|
      @families[key] ||= { couple: }
      partner_id = (key - [person.id]).first
      @people[Person.find(partner_id)] ||= nil if partner_id
    end
  end

  # The person's couples in their order, then parent pairs of children with no couple record.
  # A couple with one partner and no children (a placeholder) is no family.
  def families_of(person)
    families = person.couples.index_by { |couple| [couple.man_id, couple.woman_id] }
    parent_pairs(person).each { |key| families[key] ||= nil }
    families.reject { |key, _| key.compact.one? && children(key).empty? }
  end

  def parent_pairs(person)
    Person.where(father_id: person.id).or(Person.where(mother_id: person.id)).order(:id)
          .map { |child| [child.father_id, child.mother_id] }
  end

  def children(key)
    Person.where(father_id: key[0], mother_id: key[1]).order(:id).to_a
  end

  def individual_lines(person)
    [
      "0 @#{@people[person]}@ INDI", "1 NAME #{format_name(person.first_name, person.last_name)}",
      "1 SEX #{{ 'male' => 'M', 'female' => 'F' }.fetch(person.gender, 'U')}",
      *event_lines('BIRT', person.birth_date), *baptism_lines(person), *event_lines('DEAT', person.end_date),
      *family_links(person)
    ]
  end

  def family_links(person)
    spouse = @families.filter_map { |key, family| "1 FAMS @#{family[:id]}@" if key.include?(person.id) }
    parents = @families[[person.father_id, person.mother_id]]
    parents ? spouse << "1 FAMC @#{parents[:id]}@" : spouse
  end

  def family_lines(key, family)
    couple = family[:couple]
    ["0 @#{family[:id]}@ FAM", *spouse_lines(key), *event_lines('MARR', couple&.start_date),
     *event_lines('DIV', couple&.end_date), *child_lines(key)]
  end

  def spouse_lines(key)
    key.zip(%w[HUSB WIFE]).filter_map { |id, tag| "1 #{tag} @#{@people[Person.find(id)]}@" if id }
  end

  def child_lines(key)
    children(key).filter_map { |child| "1 CHIL @#{@people[child]}@" if @people[child] }
  end

  def event_lines(tag, date)
    date.present? ? ["1 #{tag}", "2 DATE #{date}"] : []
  end

  def preload_godparents(people)
    ActiveRecord::Associations::Preloader.new(records: people, associations: { godparent_links: :godparent }).call
  end

  def baptism_lines(person)
    links = person.godparent_links.sort_by(&:id)
    return [] if person.baptism_date.blank? && person.baptism_place.blank? && links.none?

    [
      '1 BAPM',
      ("2 DATE #{person.baptism_date}" if person.baptism_date.present?),
      ("2 PLAC #{person.baptism_place}" if person.baptism_place.present?),
      *links.flat_map { |link| godparent_lines(link) }
    ].compact
  end

  def godparent_lines(link)
    xref = @people[link.godparent] if link.godparent
    return ["1 ASSO @#{xref}@", '2 RELA Godparent'] if xref

    ["2 NOTE Godparent: #{link.display_name}"]
  end

  def format_name(first_name, last_name)
    first = first_name.to_s.strip
    last = last_name.to_s.strip
    if last.present?
      "#{first} /#{last}/".strip
    else
      first
    end
  end
end
