# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Facebook::Profile do
  let(:people_link) { 'https://www.facebook.com/people/James-Smithson/pfbid02abcdefgh12/?__cft__[0]=AZW' }

  describe '.id_for' do
    it 'reads the username of a profile link in any case, ignoring what follows it' do
      expect(described_class.id_for('https://www.facebook.com/Kolya.Petrov.10203?__cft__[0]=AZW'))
        .to eq 'kolya.petrov.10203'
      expect(described_class.id_for('https://facebook.com/kolya.petrov.10203/friends')).to eq 'kolya.petrov.10203'
    end

    it 'reads the number of a profile without a username' do
      expect(described_class.id_for('https://www.facebook.com/profile.php?id=100012345678&sk=friends'))
        .to eq '100012345678'
      expect(described_class.id_for('https://www.facebook.com/people/Anna-Petrova/100012345678/'))
        .to eq '100012345678'
    end

    it 'reads the id of a profile linked by name and id' do
      expect(described_class.id_for(people_link)).to eq 'pfbid02abcdefgh12'
    end

    it 'finds no profile in other links' do
      expect(described_class.id_for('https://www.facebook.com/permalink.php?story_fbid=1')).to be_nil
      expect(described_class.id_for('https://www.facebook.com/me')).to be_nil
      expect(described_class.id_for('https://www.facebook.com/groups/12345')).to be_nil
      expect(described_class.id_for('https://www.facebook.com/people/Anna-Petrova')).to be_nil
      expect(described_class.id_for('https://example.com/kolya.petrov.10203')).to be_nil
      expect(described_class.id_for('not a link')).to be_nil
    end
  end

  describe '.url_for' do
    it 'keeps the profile part of the link only' do
      expect(described_class.url_for('https://www.facebook.com/Kolya.Petrov.10203/friends?sk=1'))
        .to eq 'https://www.facebook.com/kolya.petrov.10203'
      expect(described_class.url_for(people_link)).to eq 'https://www.facebook.com/people/James-Smithson/pfbid02abcdefgh12'
    end

    it 'links a numbered profile the same way however it was linked' do
      expect(described_class.url_for('https://www.facebook.com/people/Anna-Petrova/100012345678/'))
        .to eq 'https://www.facebook.com/profile.php?id=100012345678'
    end
  end

  describe 'reading the profile page' do
    let(:link) { 'https://www.facebook.com/Kolya.Petrov.10203?__cft__[0]=AZW' }
    let(:page_url) { 'https://www.facebook.com/kolya.petrov.10203' }
    let(:photo_url) { 'https://scontent.example.fbcdn.net/v/photo.jpg' }

    before { allow(URI).to receive(:parse).and_call_original }

    def stub_uri(url)
      URI.parse(url).tap { |uri| allow(URI).to receive(:parse).with(url).and_return(uri) }
    end

    def stub_read(url, body)
      allow(stub_uri(url)).to receive(:open).and_yield(StringIO.new(body))
    end

    it 'loads the name and the link without what follows the profile' do
      stub_read(page_url, '<html><head><meta property="og:title" content="Анна  Мария Петрова" /></head></html>')

      expect(described_class.load(link)).to eq(url: page_url, first_name: 'Анна', last_name: 'Мария Петрова')
    end

    it 'reports a profile that Facebook hides from visitors' do
      stub_read(page_url, '<html><head><title>Facebook</title></head></html>')

      expect { described_class.load(link) }.to raise_error(described_class::Error, described_class::HIDDEN_PROFILE)
    end

    it 'downloads the profile photo of the page named after the profile' do
      stub_read(page_url, %(<html><head><meta property="og:image" content="#{photo_url}" /></head></html>))
      stub_read(photo_url, 'photo')

      photo = described_class.photo(link)

      expect(photo[:filename]).to eq 'facebook-kolya.petrov.10203'
      expect(photo[:io].read).to eq 'photo'
    end

    it 'reports a profile page without a photo' do
      stub_read(page_url, '<html></html>')

      expect { described_class.photo(link) }.to raise_error(described_class::Error, /no public photo/)
    end

    it 'reports the grey placeholder of a hidden photo instead of downloading it' do
      placeholder = 'https://scontent.example.fbcdn.net/v/t1.30497-1/grey.png?stp=dst-png'
      stub_read(page_url, %(<html><head><meta property="og:image" content="#{placeholder}" /></head></html>))

      expect { described_class.photo(link) }.to raise_error(described_class::Error, /no public photo/)
    end

    it 'reports a link that is not a Facebook profile without loading anything' do
      expect { described_class.photo('https://www.facebook.com/groups/12345') }
        .to raise_error(described_class::Error, /Facebook profile link/)
    end

    it 'reports a profile that cannot be loaded' do
      allow(stub_uri(page_url)).to receive(:open).and_raise(SocketError, 'offline')

      expect { described_class.photo(link) }.to raise_error(described_class::Error, /offline/)
    end
  end
end
