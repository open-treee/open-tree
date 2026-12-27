require 'rails_helper'

RSpec.describe Instagram::NetworkPhoto do
  describe '.valid_url?' do
    it 'accepts Instagram avatar URLs on both supported CDNs' do
      expect(described_class.valid_url?('https://scontent.cdninstagram.com/avatar.jpg')).to be true
      expect(described_class.valid_url?('https://instagram.example-1.fna.fbcdn.net/avatar.jpg')).to be true
    end

    it 'rejects unrelated and lookalike hosts' do
      expect(described_class.valid_url?('https://other.example-1.fna.fbcdn.net/avatar.jpg')).to be false
      expect(described_class.valid_url?('https://instagram.example-1.fna.fbcdn.net.example.com/avatar.jpg')).to be false
    end
  end
end
