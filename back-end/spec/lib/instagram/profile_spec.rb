# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Instagram::Profile do
  let(:profile_url) { 'https://instagram.com/anna/?igsh=abc' }
  let(:photo_url) { 'https://scontent.cdninstagram.com/anna.jpg' }
  let(:title) { 'Анна Мария Иванова (&#064;anna) &#x2022; Instagram photos and videos' }
  let(:profile_html) do
    %(<html><head><meta property="og:title" content="#{title}" />
      <meta property="og:image" content="#{photo_url}" /></head></html>)
  end

  before { allow(URI).to receive(:parse).and_call_original }

  def stub_uri(url)
    URI.parse(url).tap { |uri| allow(URI).to receive(:parse).with(url).and_return(uri) }
  end

  def stub_read(url, body)
    allow(stub_uri(url)).to receive(:open).and_yield(StringIO.new(body))
  end

  it 'reads the name and the canonical link from the profile page' do
    stub_read(profile_url, profile_html)

    profile = described_class.load(profile_url)

    expect(profile).to have_attributes(url: 'https://www.instagram.com/anna/', first_name: 'Анна',
                                       last_name: 'Мария Иванова')
  end

  context 'when the profile has no display name' do
    let(:title) { '(&#064;anna) &#x2022; Instagram photos and videos' }

    it 'leaves the name blank' do
      stub_read(profile_url, profile_html)

      expect(described_class.load(profile_url)).to have_attributes(first_name: nil, last_name: nil)
    end
  end

  describe '#city' do
    def city_from(bio)
      description = "1 Followers, 2 Following, 3 Posts - Anna (&#064;anna) on Instagram: &quot;#{bio}&quot;"
      stub_read(profile_url, %(<html><head><meta content="#{description}" name="description" /></head></html>))
      described_class.load(profile_url).city
    end

    it 'reads the place marked with a pin in the bio' do
      expect(city_from("Мама двоих\n📍 Одеса, Україна &#x1f1fa;&#x1f1e6;")).to eq 'Одеса'
    end

    it 'reads a name of several words up to the next pin' do
      expect(city_from('📍St. Petersburg📍Kryvyi Rih')).to eq 'St. Petersburg'
    end

    it 'finds no city without a pin' do
      expect(city_from('Born in Odesa, living in Kyiv')).to be_nil
    end

    it 'finds no city in a sentence after the pin' do
      expect(city_from('📍 living my best life here')).to be_nil
    end

    it 'finds no city on a page without a bio' do
      stub_read(profile_url, profile_html)

      expect(described_class.load(profile_url).city).to be_nil
    end
  end

  it 'downloads the profile photo named after the username' do
    stub_read(profile_url, profile_html)
    stub_read(photo_url, 'photo')

    photo = described_class.load(profile_url).photo

    expect(photo).to include(filename: 'instagram-anna.jpg', content_type: 'image/jpeg')
    expect(photo[:io].read).to eq 'photo'
  end

  it 'rejects a link that is not an Instagram profile' do
    expect { described_class.load('https://example.com/anna') }
      .to raise_error(described_class::Error, /Instagram profile link/)
  end

  it 'reports a profile page without a photo' do
    stub_read(profile_url, '<html></html>')

    expect { described_class.load(profile_url).photo }.to raise_error(described_class::Error, /no public photo/)
  end

  it 'reports a profile that cannot be loaded' do
    allow(stub_uri(profile_url)).to receive(:open).and_raise(SocketError, 'offline')

    expect { described_class.load(profile_url) }.to raise_error(described_class::Error, /offline/)
  end
end
