require 'rails_helper'
require 'tmpdir'

RSpec.describe Instagram::FollowGraph do
  describe '.open' do
    it 'rejects an individual Chrome profile before launching the browser' do
      Dir.mktmpdir do |directory|
        FileUtils.touch(File.join(directory, 'Preferences'))
        allow(ENV).to receive(:fetch).and_call_original
        allow(ENV).to receive(:fetch).with(described_class::PROFILE_DIRECTORY_ENV, nil).and_return(directory)
        expect(Ferrum::Browser).not_to receive(:new)

        expect { described_class.open }.to raise_error(described_class::Error, /individual Chrome profile/)
      end
    end

    it 'refuses to start while a Chrome window still uses the profile' do
      Dir.mktmpdir do |directory|
        File.symlink("laptop.local-#{Process.pid}", File.join(directory, 'SingletonLock'))
        allow(ENV).to receive(:fetch).and_call_original
        allow(ENV).to receive(:fetch).with(described_class::PROFILE_DIRECTORY_ENV, nil).and_return(directory)
        allow(Ferrum::Browser).to receive(:new)

        expect { described_class.open }.to raise_error(described_class::Error, /Quit the Chrome window/)
        expect(Ferrum::Browser).not_to have_received(:new)
      end
    end

    it 'starts Chrome when the profile lock was left by a Chrome that is gone' do
      Dir.mktmpdir do |directory|
        finished = Process.spawn('true')
        Process.wait(finished)
        File.symlink("laptop.local-#{finished}", File.join(directory, 'SingletonLock'))
        allow(ENV).to receive(:fetch).and_call_original
        allow(ENV).to receive(:fetch).with(described_class::PROFILE_DIRECTORY_ENV, nil).and_return(directory)
        timeout = Ferrum::ProcessTimeoutError.new(described_class::PAGE_WAIT, '')
        allow(Ferrum::Browser).to receive(:new).and_raise(timeout)

        expect { described_class.open }.to raise_error(described_class::Error, /timed out starting/)
      end
    end

    it 'explains how to release the Chrome profile when startup times out' do
      Dir.mktmpdir do |directory|
        allow(ENV).to receive(:fetch).and_call_original
        allow(ENV).to receive(:fetch).with(described_class::PROFILE_DIRECTORY_ENV, nil).and_return(directory)
        timeout = Ferrum::ProcessTimeoutError.new(described_class::PAGE_WAIT, '')
        allow(Ferrum::Browser).to receive(:new).and_raise(timeout)

        expect { described_class.open }.to raise_error(described_class::Error, /quit that Chrome instance/i)
      end
    end
  end

  describe '#following_and_followers' do
    let(:profile_url) { 'https://www.instagram.com/seed/' }
    let(:network) { instance_double(Ferrum::Network, clear: nil, status: nil) }
    let(:page) { instance_double(Ferrum::Page, network:, current_url: profile_url, go_to: nil, at_css: nil) }
    let(:followers) { instance_double(Ferrum::Node, text: '1 follower', click: nil) }
    let(:following) { instance_double(Ferrum::Node, text: '12 following', click: nil) }

    it 'opens both dialogs from count controls that link back to the profile' do
      allow(page).to receive(:css).and_return([following, followers])
      allow(page).to receive(:evaluate).with(anything, '/seed/followers', anything, anything)
                                       .and_return('links' => ['https://www.instagram.com/follower/'],
                                                   'at_end' => true, 'busy' => false)
      allow(page).to receive(:evaluate).with(anything, '/seed/following', anything, anything)
                                       .and_return('links' => ['https://www.instagram.com/followed/'],
                                                   'at_end' => true, 'busy' => false)

      expect(described_class.new(page).following_and_followers(profile_url)).to contain_exactly('follower', 'followed')
      expect(followers).to have_received(:click).once
      expect(following).to have_received(:click).once
    end
  end
end
