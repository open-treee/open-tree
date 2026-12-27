# frozen_string_literal: true

class GedcomParser
  Person = Struct.new(
    :id,
    :first_name,
    :last_name,
    :sex,
    :birth_date,
    :death_date,
    :parent_family_id,
    :photo_url,
    keyword_init: true
  )
  Family = Struct.new(:id, :husband_id, :wife_id, :child_ids, :start_date, :end_date, keyword_init: true)

  def self.parse(content) = new.parse(content)

  def initialize
    @people = {}
    @families = {}
  end

  def parse(content)
    content.to_s.each_line { |line| parse_line(line) }
    link_children
    { people: @people, families: @families }
  end

  private

  def parse_line(line)
    parts = line.strip.split
    level, tag = parts
    return start_record(parts) if level == '0'
    return if @record.nil? || tag.blank?

    value = Array(parts[2..]).join(' ')
    if @record.is_a?(Person)
      parse_person(tag, value, level)
    else
      parse_family(tag, value, level)
    end
  end

  def start_record(parts)
    @current_event = nil
    @record = nil
    return unless parts.length >= 3 && parts[1].start_with?('@')

    id = parts[1].delete('@')
    @record = case parts[2]
              when 'INDI' then @people[id] ||= Person.new(id: id)
              when 'FAM' then @families[id] ||= Family.new(id: id, child_ids: [])
              end
  end

  def parse_person(tag, value, level)
    reset_media(level, tag)
    case tag
    when 'NAME' then parse_name(value)
    when 'DATE' then parse_date(value)
    when 'FILE'
      @record.photo_url = value.strip.presence if @current_media == :object && @record.photo_url.blank?
    else
      parse_person_attribute(tag, value)
    end
  end

  def reset_media(level, tag)
    @current_media = nil if level == '1' && tag != 'OBJE'
  end

  def parse_person_attribute(tag, value)
    case tag
    when 'SEX' then @record.sex = value.strip
    when 'FAMC' then @record.parent_family_id ||= value.delete('@').presence
    when 'BIRT' then @current_event = :birth
    when 'DEAT' then @current_event = :death
    when 'OBJE' then @current_media = :object
    end
  end

  def parse_name(value)
    cleaned = value.strip
    if cleaned.include?('/')
      first, last = cleaned.split('/')
      @record.first_name = first.to_s.strip.presence
      @record.last_name = last.to_s.strip.presence
    else
      @record.first_name = cleaned.presence
    end
  end

  def parse_date(value)
    @record.birth_date = value.strip.presence if @current_event == :birth
    @record.death_date = value.strip.presence if @current_event == :death
    @current_event = nil
  end

  # MARR and DIV dates become the relationship's start and end; nothing is guessed when absent.
  def parse_family(tag, value, level)
    return @record[@current_event] = value.strip.presence if tag == 'DATE' && @current_event

    @current_event = { 'MARR' => :start_date, 'DIV' => :end_date }[tag] if level == '1'
    case tag
    when 'HUSB' then @record.husband_id = value.delete('@')
    when 'WIFE' then @record.wife_id = value.delete('@')
    when 'CHIL' then @record.child_ids.push(*value.delete('@').presence)
    end
  end

  def link_children
    @families.each_value do |family|
      family.child_ids.each do |child_id|
        person = @people[child_id] ||= Person.new(id: child_id)
        person.parent_family_id ||= family.id
      end
    end
  end
end
