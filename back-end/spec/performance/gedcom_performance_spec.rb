# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GEDCOM performance' do
  def gedcom_source(individuals)
    lines = ['0 HEAD', '1 SOUR Open Tree']
    individuals.times { |i| lines.concat(individual_lines(i)) }
    (individuals / 2).times do |f|
      lines << "0 @F#{f}@ FAM"
      lines << "1 HUSB @I#{f * 2}@"
      lines << "1 WIFE @I#{(f * 2) + 1}@"
    end
    lines << '0 TRLR'
    lines.join("\n")
  end

  def individual_lines(index)
    [
      "0 @I#{index}@ INDI",
      "1 NAME Person#{index} /Family#{index}/",
      "1 SEX #{index.even? ? 'M' : 'F'}",
      '1 BIRT',
      "2 DATE 1 JAN 19#{50 + (index % 50)}",
      "1 FAMS @F#{index / 2}@"
    ]
  end

  describe 'GedcomParser.parse' do
    let(:source) { gedcom_source(1_000) }

    it 'parses a 1000-individual file well under a tenth of a second' do
      expect { GedcomParser.parse(source) }.to perform_under(100).ms.warmup(2).times.sample(10).times
    end

    it 'scales no worse than linearly with file size' do
      small = gedcom_source(250)
      large = gedcom_source(1_000)

      # 4x the input must not cost anything like 4x-squared time.
      expect { GedcomParser.parse(large) }
        .to perform_slower_than { GedcomParser.parse(small) }.at_most(10).times
    end
  end

  describe 'GedcomExporter#to_gedcom' do
    let!(:root) { FactoryBot.create(:couple) }

    before do
      parent = root
      50.times do
        man = FactoryBot.create(:person, gender: 'male', father: parent.man, mother: parent.woman)
        parent = FactoryBot.create(:couple, man:)
      end
    end

    it 'exports a 51-couple tree within the current budget' do
      exporter = GedcomExporter.new(root.reload)

      expect { exporter.to_gedcom }.to perform_under(500).ms.warmup(1).times.sample(5).times
    end
  end
end
