# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GEDCOM data' do
  let(:source) { Rails.root.join('spec/fixtures/family.ged').read }

  it 'parses names, events, photos and parent relationships' do
    parsed = GedcomParser.parse(source)

    expect(parsed[:people]['I1'].to_h).to include(
      first_name: 'John', last_name: 'Root', sex: 'M', birth_date: '1 JAN 1950',
      death_date: '2 FEB 2020', photo_url: 'https://example.test/john.jpg'
    )
    expect(parsed[:people]['I4'].to_h).to include(first_name: 'Partner', last_name: nil)
    expect(parsed[:people]['I6'].parent_family_id).to eq('F1')
    expect(parsed[:families]['F1'].to_h).to eq(
      id: 'F1', husband_id: 'I1', wife_id: 'I2', child_ids: %w[I3 I5 I6], start_date: nil, end_date: nil
    )
  end

  it 'imports people once, with couples, parents and deferred avatars' do
    allow(GedcomImporter).to receive(:attach_avatar)

    couples = Couple.find(GedcomImporter.import!(StringIO.new(source)))
    john, jane, son, partner, daughter, unknown = %w[John Jane Son Partner Daughter Unknown].map do |name|
      Person.find_by!(first_name: name)
    end

    expect(couples.map { |couple| [couple.man, couple.woman] })
      .to eq([[john, jane], [son, partner], [nil, daughter], [unknown, nil]])
    expect([son, daughter, unknown].map { |child| [child.father, child.mother] }).to all(eq([john, jane]))
    expect(john.attributes).to include('gender' => 'male', 'birth_date' => '1 JAN 1950', 'end_date' => '2 FEB 2020')
    expect(GedcomImporter).to have_received(:attach_avatar).with(john, 'https://example.test/john.jpg')
  end

  it 'imports Cyrillic names from a file read as bytes' do
    allow(GedcomImporter).to receive(:attach_avatar)
    gedcom = "0 HEAD\n1 CHAR UTF-8\n0 @I1@ INDI\n1 NAME Иван /Петров/\n1 SEX M\n0 TRLR\n"

    GedcomImporter.import!(StringIO.new(gedcom.b))

    expect(Person.name_search('иван петров').pluck(:first_name, :last_name)).to eq([%w[Иван Петров]])
  end

  it 'exports one INDI per person with their families' do
    allow(GedcomImporter).to receive(:attach_avatar)
    root = Couple.find(GedcomImporter.import!(source).first)
    exporter = GedcomExporter.new(root)

    output = exporter.to_gedcom

    expect(output).to start_with("0 HEAD\n1 SOUR Open Tree\n1 GEDC\n2 VERS 5.5.1\n1 CHAR UTF-8\n")
    expect(output).to include(
      "0 @I1@ INDI\n1 NAME John /Root/\n1 SEX M\n1 BIRT\n2 DATE 1 JAN 1950\n1 DEAT\n2 DATE 2 FEB 2020\n1 FAMS @F1@"
    )
    expect(output).to include("0 @F1@ FAM\n1 HUSB @I1@\n1 WIFE @I2@\n1 CHIL @I3@\n1 CHIL @I5@\n1 CHIL @I6@")
    expect(output).to include("0 @I3@ INDI\n1 NAME Son /Root/\n1 SEX M\n1 FAMS @F2@\n1 FAMC @F1@")
    expect(output).to end_with('0 TRLR')
    expect(exporter.to_gedcom).to eq(output)
  end

  it 'imports and exports baptism date, place and godparents' do
    allow(GedcomImporter).to receive(:attach_avatar)
    gedcom = <<~GED
      0 HEAD
      1 CHAR UTF-8
      0 @I1@ INDI
      1 NAME Mila /Root/
      1 SEX F
      1 BAPM
      2 DATE 15 MAY 2010
      2 PLAC Odesa
      1 ASSO @I2@
      2 RELA Godparent
      2 NOTE Godparent: Aunt Olga
      0 @I2@ INDI
      1 NAME Oleg /Morozov/
      1 SEX M
      0 TRLR
    GED

    parsed = GedcomParser.parse(gedcom)
    expect(parsed[:people]['I1'].to_h).to include(
      baptism_date: '15 MAY 2010', baptism_place: 'Odesa', godparent_ids: ['I2'], godparent_names: ['Aunt Olga']
    )

    GedcomImporter.import!(StringIO.new(gedcom))
    child = Person.find_by!(first_name: 'Mila')
    godparent = Person.find_by!(first_name: 'Oleg')
    expect(child).to have_attributes(baptism_date: '15 MAY 2010', baptism_place: 'Odesa')
    expect(child.godparents_for_api).to contain_exactly(
      { id: godparent.uuid, name: 'Oleg Morozov', deleted: false },
      { id: nil, name: 'Aunt Olga', deleted: false }
    )

    Couple.create!(woman: child) unless child.couples.any?
    output = GedcomExporter.new(child.couples.first).to_gedcom
    expect(output).to include("1 BAPM\n2 DATE 15 MAY 2010\n2 PLAC Odesa")
    oleg_xref = output[/0 @(I\d+)@ INDI\n1 NAME Oleg \/Morozov\//, 1]
    expect(output).to include("1 ASSO @#{oleg_xref}@\n2 RELA Godparent")
    expect(output).to include('2 NOTE Godparent: Aunt Olga')
  end

  it 'does not take a later place or date as baptism details' do
    parsed = GedcomParser.parse(<<~GED)
      0 @I1@ INDI
      1 NAME Mila /Root/
      1 BAPM
      2 DATE 15 MAY 2010
      1 RESI
      2 PLAC Kyiv
      2 DATE 2012
    GED

    expect(parsed[:people]['I1']).to have_attributes(baptism_date: '15 MAY 2010', baptism_place: nil)
  end

  it 'keeps parser state separate between records and calls' do
    content = "0 @I1@ INDI\n1 BIRT\n2 DATE 1950\n2 DATE 2000\n1 OBJE\n2 FILE first.jpg\n2 FILE second.jpg\n"
    content += "1 NAME Ada /Root/\n1 FAMC @F1@\n1 FAMC @F2@\n0 HEAD\n1 NAME Ignored\n0 @I2@ INDI\n2 DATE 2010\n"

    parsed = GedcomParser.parse(content)

    expect(parsed[:people]['I1'].to_h).to include(
      first_name: 'Ada',
      birth_date: '1950',
      photo_url: 'first.jpg',
      parent_family_id: 'F1'
    )
    expect(parsed[:people]['I2'].birth_date).to be_nil
    expect(GedcomParser.parse('')).to eq(people: {}, families: {})
  end

  it 'rolls back all imported people and couples when creating a later family fails' do
    allow(Couple).to receive(:create!).and_wrap_original do |method, attributes|
      raise ActiveRecord::RecordInvalid if attributes[:man]&.first_name == 'Son'

      method.call(attributes)
    end
    allow(GedcomImporter).to receive(:attach_avatar)

    expect { GedcomImporter.import!(source) }.to raise_error(ActiveRecord::RecordInvalid)
    expect([Person.count, Couple.count]).to eq([0, 0])
    expect(GedcomImporter).not_to have_received(:attach_avatar)
  end

  it 'attaches an HTTP avatar with the existing download limits' do
    attachment = instance_double(ActiveStorage::Attached::One, attached?: false, attach: nil)
    person = instance_double(Person, avatar: attachment)
    uri = URI.parse('https://example.test/john.jpg')
    file = StringIO.new('photo')
    allow(URI).to receive(:parse).with(uri.to_s).and_return(uri)
    allow(uri).to receive(:open).with(open_timeout: 5, read_timeout: 10).and_yield(file)

    GedcomImporter.attach_avatar(person, uri.to_s)

    expect(attachment).to have_received(:attach).with(io: file, filename: 'john.jpg', content_type: nil)
  end

  describe 'a person with several spouses (docs/epics/multiple-spouses.md, T6)' do
    before { allow(GedcomImporter).to receive(:attach_avatar) }

    def indi(id, name, sex) = "0 @#{id}@ INDI\n1 NAME #{name}\n1 SEX #{sex}"

    def fam(id, husband, wife, children = [], married = nil)
      lines = ["0 @#{id}@ FAM"]
      lines << "1 HUSB @#{husband}@" if husband
      lines << "1 WIFE @#{wife}@" if wife
      lines.push('1 MARR', '2 PLAC Moscow', "2 DATE #{married}") if married
      lines.concat(children.map { |child| "1 CHIL @#{child}@" }).join("\n")
    end

    # "Father & Mother" => children, by first name.
    def families
      Couple.all.sort_by(&:id).to_h do |couple|
        names = [couple.man, couple.woman].compact.map(&:first_name).join(' & ')
        [names, couple.common_children.or(Person.where(father: couple.man, mother: nil).where.not(father: nil))
                      .order(:first_name).pluck(:first_name)]
      end
    end

    let(:records) do
      [indi('I1', 'Ivan /Petrov/', 'M'), indi('I2', 'Anna', 'F'), indi('I3', 'Maria', 'F'), indi('I4', 'Olga', 'F'),
       indi('I5', 'Petr', 'M'), indi('I6', 'Vera', 'F'),
       fam('F1', 'I1', 'I2', %w[I5], '1990'), fam('F2', 'I1', 'I3', %w[I6]), fam('F3', 'I1', 'I4')]
    end
    let(:expected) do
      { 'Ivan & Anna' => %w[Petr], 'Ivan & Maria' => %w[Vera], 'Ivan & Olga' => [], 'Petr' => [], 'Vera' => [] }
    end

    it 'imports Ivan once with three wives and each child under its own pair, in any record order' do
      GedcomImporter.import!(records.join("\n"))
      expect(Person.where(first_name: 'Ivan').count).to eq(1)
      expect(families).to eq(expected)
      expect(Couple.find_by!(woman: Person.find_by!(first_name: 'Anna')).start_date).to eq('1990')

      [Couple, Person].each(&:delete_all)
      GedcomImporter.import!(records.reverse.join("\n"))
      expect(families.transform_values(&:sort)).to eq(expected)
    end

    it 'imports the mirror case: Anna with three husbands' do
      GedcomImporter.import!([indi('I1', 'Anna', 'F'), indi('I2', 'Ivan', 'M'), indi('I3', 'Oleg', 'M'),
                              indi('I4', 'Boris', 'M'), indi('I5', 'Petr', 'M'),
                              fam('F1', 'I2', 'I1', %w[I5]), fam('F2', 'I3', 'I1'), fam('F3', 'I4', 'I1')].join("\n"))

      expect(Person.where(first_name: 'Anna').count).to eq(1)
      expect(families).to include('Ivan & Anna' => %w[Petr], 'Oleg & Anna' => [], 'Boris & Anna' => [])
    end

    it 'keeps one known parent without inventing the other or a marriage' do
      GedcomImporter.import!([indi('I1', 'Ivan', 'M'), indi('I2', 'Lev', 'M'), fam('F1', 'I1', nil, %w[I2])].join("\n"))

      lev = Person.find_by!(first_name: 'Lev')
      expect([lev.father.first_name, lev.mother, Person.count]).to eq(['Ivan', nil, 2])
      expect(families).to eq('Ivan' => %w[Lev], 'Lev' => [])
    end

    it 'exports and re-imports into an empty database with the same people and relations' do
      GedcomImporter.import!(records.join("\n"))
      before = [Person.count, families]
      output = GedcomExporter.new(Couple.find_by!(woman: Person.find_by!(first_name: 'Anna'))).to_gedcom

      expect(output.scan(/^1 NAME Ivan/).size).to eq(1)
      expect(output).to include("1 MARR\n2 DATE 1990")
      [Couple, Person].each(&:delete_all)
      GedcomImporter.import!(output)
      expect([Person.count, families]).to eq(before)
    end
  end
end
