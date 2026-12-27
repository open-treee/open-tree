# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: activities
#
#  id            :integer          not null, primary key
#  action        :string           not null
#  changeset     :json             not null
#  subject_name  :string           not null
#  subject_type  :string           not null
#  created_at    :datetime         not null
#  admin_user_id :integer
#  person_id     :integer
#  subject_id    :bigint           not null
#
# Indexes
#
#  index_activities_on_admin_user_id                (admin_user_id)
#  index_activities_on_created_at                   (created_at)
#  index_activities_on_person_id                    (person_id)
#  index_activities_on_subject_type_and_subject_id  (subject_type,subject_id)
#
# Foreign Keys
#
#  admin_user_id  (admin_user_id => admin_users.id) ON DELETE => nullify
#  person_id      (person_id => people.id) ON DELETE => nullify
#
RSpec.describe Activity do
  let(:admin_user) { FactoryBot.create(:admin_user) }

  before { Current.admin_user = admin_user }
  after { Current.reset }

  it 'records who added a person' do
    person = FactoryBot.create(:person, first_name: 'Ivan', last_name: 'Petrov')

    expect(described_class.last).to have_attributes(subject_type: 'Person', subject_id: person.id, action: 'created',
                                                    subject_name: 'Ivan Petrov', person:, admin_user:)
  end

  it 'records what changed, with parents as names' do
    father = FactoryBot.create(:person, first_name: 'Oleg', gender: 'male')
    person = FactoryBot.create(:person, first_name: 'Ivan')

    person.update!(first_name: 'Ivan II', father:)

    expect(described_class.last).to have_attributes(action: 'updated', person:)
    expect(described_class.last.changeset).to eq('first_name' => ['Ivan', 'Ivan II'], 'father_id' => [nil, 'Oleg'])
  end

  it 'tells a soft delete and a restore from an edit' do
    person = FactoryBot.create(:person)

    person.update!(deleted_at: Time.current)
    expect(described_class.last).to have_attributes(action: 'deleted', changeset: {})

    person.update!(deleted_at: nil)
    expect(described_class.last).to have_attributes(action: 'restored', changeset: {})
  end

  it 'keeps the name of a hard-deleted person' do
    person = FactoryBot.create(:person, first_name: 'Gone')

    Person::HardDelete.call(person)

    expect(described_class.last).to have_attributes(action: 'deleted', subject_name: 'Gone', person: nil)
    expect(described_class.where(subject_id: person.id, subject_type: 'Person').pluck(:person_id)).to all(be_nil)
  end

  it 'skips saves that change nothing and couples of a single person' do
    person = FactoryBot.create(:person)
    expect { person.save! }.not_to change(described_class, :count)
    expect { Couple.create!(man: person) }.not_to change(described_class, :count)
  end

  it 'records a new pair under the man' do
    couple = FactoryBot.create(:couple)

    expect(described_class.where(subject_type: 'Couple').last).to have_attributes(action: 'created', person: couple.man)
  end

  it 'records a new photo and its comments under the person, but not the comments a photo takes away' do
    person = FactoryBot.create(:person)
    photo = Photo.create!(person:, description: 'At the sea')
    author = Author.create!(first_name: 'Anna', last_name: 'K')
    photo.comments.create!(author:, body: 'Lovely')

    expect(described_class.last(2).map { |entry| [entry.subject_type, entry.subject_name, entry.person] })
      .to eq [['Photo', 'At the sea', person], ['PhotoComment', 'Lovely', person]]
    expect { photo.destroy! }.to change(described_class, :count).by(1)
  end

  it 'pages newest first' do
    entries = Array.new(Activity::PAGE_SIZE + 1) { FactoryBot.create(:person) }
    first_page = described_class.page

    expect(first_page.first.subject_id).to eq entries.last.id
    expect(described_class.page(before: first_page.last.id).map(&:subject_id)).to eq [entries.first.id]
  end
end
