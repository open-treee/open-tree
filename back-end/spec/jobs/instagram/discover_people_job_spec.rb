require 'rails_helper'

RSpec.describe Instagram::DiscoverPeopleJob do
  let(:graph) { instance_double(Instagram::FollowGraph) }
  let(:photo_url) { 'https://scontent.cdninstagram.com/avatar.jpg' }
  let(:photo) { Rails.root.join('spec/fixtures/avatar.jpg').binread }

  before do
    instagram_urls = ['https://instagram.com/SEED/', 'http://instagram.com/KNOWN?igsh=test']
    FactoryBot.create(:person, first_name: 'Иван', last_name: 'Йорданов', instagram_urls:)
    FactoryBot.create(:pending_person, instagram_url: 'https://instagram.com/rejected/', rejected_at: Time.current)
    FactoryBot.create(:pending_person, instagram_url: 'https://instagram.com/queued/')

    allow(Instagram::FollowGraph).to receive(:open).and_yield(graph)
    allow(graph).to receive(:following_and_followers)
      .with('https://www.instagram.com/seed/').and_return(%w[rejected known queued ivan.yordanov unrelated])
    allow(graph).to receive(:following_and_followers)
      .with('https://www.instagram.com/known/').and_return(%w[ivan.yordanov other.yordanov])
    allow(graph).to receive(:profile).with('unrelated').and_return(display_name: 'Jane Smith')
    allow(graph).to receive(:profile).with('ivan.yordanov').and_return(display_name: nil, photo_url:)
    allow(graph).to receive(:profile).with('other.yordanov').and_return(display_name: 'Йорданов Иван')
    network_photo = Instagram::NetworkPhoto::Result.new(photo, 'image/jpeg', 'jpg')
    allow(Instagram::NetworkPhoto).to receive(:call).with(photo_url).and_return(network_photo)
  end

  it 'queues distinct Instagram accounts with the same name and saves the avatar' do
    person_ids = Person.ids
    expect { described_class.perform_now }.to change(PendingPerson.awaiting_review, :count).by(2)
    expect(Person.ids).to eq(person_ids)
    candidate = PendingPerson.find_by!(instagram_url: 'https://www.instagram.com/ivan.yordanov/')
    expect(candidate).to have_attributes(first_name: 'Иван', last_name: 'Йорданов', gender: 'male')
    expect(candidate.avatar.download).to eq(photo)
    expect(graph).to have_received(:profile).with('ivan.yordanov').once
    expect { described_class.perform_now }.not_to change(PendingPerson, :count)
  end
end
