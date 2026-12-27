require 'rails_helper'

# == Schema Information
#
# Table name: pending_people
#
#  id            :integer          not null, primary key
#  first_name    :string
#  gender        :string
#  instagram_url :string           not null
#  last_name     :string           not null
#  rejected_at   :datetime
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_pending_people_on_instagram_url  (instagram_url) UNIQUE
#
RSpec.describe PendingPerson do
  let(:record) { FactoryBot.create(:pending_person, gender: 'female') }

  it 'moves the avatar to the new person and creates a single couple on approval' do
    Rails.root.join('spec/fixtures/avatar.jpg').open('rb') do |avatar|
      record.avatar.attach(io: avatar, filename: avatar.path, content_type: 'image/jpeg')
    end
    original_blob = record.avatar.blob

    person = record.approve!

    expect(person.avatar.blob).to eq(original_blob)
    expect(person.couples.sole).to have_attributes(man: nil, woman: person)
    expect(person.instagram_urls).to contain_exactly(record.instagram_url)
    expect(record.approve!).to be_nil
  end

  it 'leaves a candidate in review when the gender is unknown' do
    record.update!(gender: nil)

    expect { record.approve! }.to raise_error(ActiveRecord::RecordInvalid)
    expect(described_class.awaiting_review.find(record.id)).to eq(record)
  end

  it 'skips approval if the account was added to a second tree link after discovery' do
    username = Instagram::Profile.username_for(record.instagram_url)
    FactoryBot.create(:person, instagram_urls: ['https://instagram.com/another/', "http://Instagram.com/#{username.upcase}?igsh=test"])

    expect { record.approve! }.not_to change(Person, :count)
    expect(record.approve!).to be_nil
  end

  it 'keeps a rejected account out of future approvals' do
    expect(record.reject!).to be(true)
    expect(record.reload.rejected_at).to be_present
    expect(record.approve!).to be_nil
  end
end
