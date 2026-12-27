# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Odnoklassniki::Profile do
  describe '.id_for' do
    it 'reads the number or the short name of a profile link, ignoring what follows it' do
      expect(described_class.id_for(' https://ok.ru/profile/500000000001?st._aid=1 ')).to eq '500000000001'
      expect(described_class.id_for('https://m.ok.ru/profile/500000000001/friends')).to eq '500000000001'
      expect(described_class.id_for('http://www.odnoklassniki.ru/profile/500000000001')).to eq '500000000001'
      expect(described_class.id_for('https://ok.ru/Anna.Petrova')).to eq 'anna.petrova'
    end

    it 'finds no profile in other links' do
      ['https://ok.ru/', 'https://ok.ru/profile', 'https://ok.ru/profile/anna', 'https://ok.ru/group/50000000000002',
       'https://ok.ru/video/123', 'https://example.com/profile/1', 'javascript:alert(1)', 'not a link', nil].each do |link|
        expect(described_class.id_for(link)).to be_nil
      end
    end
  end

  describe '.load' do
    let(:link) { 'https://m.ok.ru/profile/500000000001?st._aid=1' }
    let(:page_url) { 'https://ok.ru/profile/500000000001' }
    let(:photo_url) { 'https://i.mycdn.me/i?r=photo' }

    before { allow(URI).to receive(:parse).and_call_original }

    def stub_uri(url)
      URI.parse(url).tap { |uri| allow(URI).to receive(:parse).with(url).and_return(uri) }
    end

    def stub_page(head)
      allow(stub_uri(page_url)).to receive(:open).and_yield(StringIO.new("<html><head>#{head}</head></html>"))
    end

    it 'reads the name and downloads the photo' do
      stub_page(%(<meta property="og:title" content="Анна Петрова | OK" />
                  <meta property="og:image" content="#{photo_url}" />))
      allow(stub_uri(photo_url)).to receive(:open).and_yield(StringIO.new('photo'))

      profile = described_class.load(link)

      expect(profile).to have_attributes(url: page_url, first_name: 'Анна', last_name: 'Петрова')
      photo = profile.photo
      expect(photo[:filename]).to eq 'odnoklassniki-500000000001'
      expect(photo[:io].read).to eq 'photo'
    end

    it 'reads the name from the page title when there is no preview title' do
      stub_page('<title>Анна Петрова | Одноклассники</title>')

      expect(described_class.load(link)).to have_attributes(first_name: 'Анна', last_name: 'Петрова')
    end

    it 'does not take the name of the site for a person' do
      stub_page('<title>Одноклассники</title>')

      expect(described_class.load(link)).to have_attributes(first_name: nil, last_name: nil)
    end

    it 'reports a profile with no photo or with a placeholder' do
      stub_page('')
      expect { described_class.load(link).photo }.to raise_error(described_class::Error, /no public photo/)

      stub_page('<meta property="og:image" content="https://st.mycdn.me/res/stub.png" />')
      expect { described_class.load(link).photo }.to raise_error(described_class::Error, /no public photo/)
    end

    it 'says that the site cannot be reached' do
      allow(stub_uri(page_url)).to receive(:open).and_raise(Net::OpenTimeout)

      expect { described_class.load(link) }.to raise_error(described_class::Error, /ok\.ru opens on the computer/)
    end

    it 'rejects another link without loading anything' do
      expect { described_class.load('https://ok.ru/group/1') }.to raise_error(described_class::Error, /profile link/)
    end
  end
end
