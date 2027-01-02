# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PartialDate do
  describe '.parse' do
    {
      '1990-09-18' => { year: 1990, month: 9, day: 18 },
      '18.09.1990' => { year: 1990, month: 9, day: 18 },
      '18 SEP 1990' => { year: 1990, month: 9, day: 18 },
      '18 сентября 1990' => { year: 1990, month: 9, day: 18 },
      '18 вересня 1990' => { year: 1990, month: 9, day: 18 },
      '1938-11' => { year: 1938, month: 11 },
      'ABT 1874' => { year: 1874 },
      '25 марта' => { month: 3, day: 25 },
      'unknown' => {},
      nil => {}
    }.each do |text, parts|
      it "reads #{text.inspect}" do
        expect(described_class.parse(text)).to eq(parts)
      end
    end
  end

  describe '.normalize' do
    {
      'March 12, 1975' => '1975-03-12',
      '12 марта 1975 г.' => '1975-03-12',
      '12 березня 1975' => '1975-03-12',
      '1975' => '1975',
      ' 12  марта ' => '12 марта',
      nil => ''
    }.each do |text, date|
      it "writes #{text.inspect} as #{date.inspect}" do
        expect(described_class.normalize(text)).to eq(date)
      end
    end
  end

  describe '.same?' do
    it 'compares the parts both dates have' do
      expect(described_class.same?('1990-09-18', '18 SEP 1990')).to be true
      expect(described_class.same?('1990-09-18', '1990')).to be true
      expect(described_class.same?('1990-09-18', '1990-09-19')).to be false
    end

    it 'cannot tell when the dates have no part in common' do
      expect(described_class.same?('1990', nil)).to be false
      expect(described_class.comparable?('1990', '25 марта')).to be false
      expect(described_class.comparable?('1990', '1991-05')).to be true
    end
  end
end
