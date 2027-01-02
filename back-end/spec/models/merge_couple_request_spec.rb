# frozen_string_literal: true

require 'rails_helper'

# == Schema Information
#
# Table name: merge_couple_requests
#
#  id            :integer          not null, primary key
#  applied_at    :datetime
#  choices       :json             not null
#  merged_couple :json
#  status        :string           default("draft"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  couple_a_id   :bigint
#  couple_b_id   :bigint
#
# Indexes
#
#  index_merge_couple_requests_on_couple_a_id  (couple_a_id)
#  index_merge_couple_requests_on_couple_b_id  (couple_b_id)
#
# Foreign Keys
#
#  couple_a_id  (couple_a_id => couples.id) ON DELETE => nullify
#  couple_b_id  (couple_b_id => couples.id) ON DELETE => nullify
#
RSpec.describe MergeCoupleRequest do
  let(:avatar_path) { Rails.root.join('spec/fixtures/avatar.jpg') }
  let(:family) do
    ivan = FactoryBot.create(:person, first_name: 'Ivan', last_name: 'Petrov', gender: 'male')
    anna = FactoryBot.create(:person, first_name: 'Anna', last_name: 'Petrova', gender: 'female')
    ivan_b = FactoryBot.create(:person, first_name: 'Ivan Sr.', last_name: 'Petrov', gender: 'male', birth_date: '1948')
    anna_b = FactoryBot.create(:person, first_name: 'Anna', gender: 'female')
    petr = FactoryBot.create(:person, first_name: 'Petr', father: ivan, mother: anna)
    petr_b = FactoryBot.create(:person, first_name: 'Petr', father: ivan_b, mother: anna_b)
    {
      ivan:, anna:, ivan_b:, anna_b:, petr:, petr_b:,
      olga: FactoryBot.create(:person, first_name: 'Olga', father: ivan_b, mother: anna_b),
      misha: FactoryBot.create(:person, first_name: 'Misha', father: petr_b),
      couple_a: Couple.find_by!(man: ivan, woman: anna).tap { |couple| couple.update!(start_date: '1970') },
      couple_b: Couple.find_by!(man: ivan_b, woman: anna_b).tap { |couple| couple.update!(start_date: '1971') }
    }
  end
  let(:request) { described_class.create!(couple_a: family[:couple_a], couple_b: family[:couple_b]) }

  def item_for(person)
    request.merge_ambiguous_items.find_by!(person_a: person)
  end

  it 'pairs the partners of both couples when created' do
    pairs = request.merge_ambiguous_items.order(:id).pluck(:person_a_id, :person_b_id)

    expect(pairs).to eq [family.values_at(:ivan, :ivan_b).map(&:id), family.values_at(:anna, :anna_b).map(&:id)]
  end

  it 'merges couple B and its people into couple A as chosen' do
    photo = FactoryBot.create(:photo, person: family[:ivan_b])
    story = FactoryBot.create(:media_item, person: family[:ivan_b])
    passport = FactoryBot.create(:document, person: family[:ivan_b])
    wedding_certificate = FactoryBot.create(:document, couple: family[:couple_b])
    letters = FactoryBot.create(:document_group, person: family[:ivan_b])
    house = FactoryBot.create(:document_group, couple: family[:couple_b])
    author = Author.for_person(family[:ivan_b]).tap(&:save!)
    frame = { x: 0.1, y: 0.1, width: 0.2, height: 0.2 }
    photo.tags.create!(person: family[:ivan_b], **frame)
    shared_photo = FactoryBot.create(:photo)
    family.values_at(:ivan, :ivan_b).each { |person| shared_photo.tags.create!(person:, **frame) }
    possible_ancestor = FactoryBot.create(:possible_ancestor, descendant: family[:ivan_b]).ancestor
    rejection = FactoryBot.create(:photo_face).rejections.create!(person: family[:ivan_b])
    request.merge_ambiguous_items.create!(person_a: family[:petr], person_b: family[:petr_b])
    family[:petr].replace_godparents!([{ person_id: family[:ivan].uuid }])
    family[:petr_b].replace_godparents!([{ person_id: family[:ivan_b].uuid }, { name: 'Aunt Olga' }])
    family[:petr_b].update!(baptism_date: '1980', baptism_place: 'Odesa')
    item_for(family[:petr]).update!(choices: { 'baptism_date' => 'b', 'baptism_place' => 'b' })
    request.update!(choices: { 'start_date' => 'b' },
                    merge_ambiguous_items_attributes: [{ id: item_for(family[:ivan]).id,
                                                         choices: { 'first_name' => 'b' } }])

    MergeCoupleRequest::Merger.new(request).merge!

    expect(Couple.exists?(family[:couple_b].id)).to be false
    expect(family[:couple_a].reload.start_date).to eq '1971'
    expect(family[:ivan].reload).to have_attributes(first_name: 'Ivan Sr.', birth_date: '1948')
    expect([photo, story, passport, letters, author, rejection].map { |each| each.reload.person }).to all eq(family[:ivan])
    expect([wedding_certificate, house].map { |each| each.reload.couple }).to all eq(family[:couple_a])
    expect([photo, shared_photo].map { |each| each.tags.reload.sole.person }).to all eq(family[:ivan])
    expect(family[:ivan].possible_ancestors).to contain_exactly(possible_ancestor)
    expect(family[:olga].reload).to have_attributes(father: family[:ivan], mother: family[:anna])
    expect(family[:misha].reload.father).to eq family[:petr]
    expect(family[:petr].reload).to have_attributes(baptism_date: '1980', baptism_place: 'Odesa')
    expect(family[:petr].godparents_for_api).to contain_exactly(
      { id: family[:ivan].uuid, name: family[:ivan].display_name, deleted: false },
      { id: nil, name: 'Aunt Olga', deleted: false }
    )
    expect(Person.where(id: family.values_at(:ivan_b, :anna_b, :petr_b).map(&:id))).to be_empty
    expect(MergedPerson.pluck(:original_person_id)).to match_array(family.values_at(:ivan_b, :anna_b,
                                                                                    :petr_b).map(&:id))
    expect(request.reload).to be_applied
  end

  it 'keeps the chosen photo on the person and moves the other one to the archive' do
    family[:ivan].avatar.attach(io: File.open(avatar_path), filename: 'ivan.jpg')
    family[:ivan_b].avatar.attach(io: File.open(avatar_path), filename: 'ivan_b.jpg')
    family[:anna_b].avatar.attach(io: File.open(avatar_path), filename: 'anna_b.jpg')
    blobs = family.values_at(:ivan, :ivan_b, :anna_b).map { |person| person.avatar.blob }

    expect { MergeCoupleRequest::Merger.new(request).merge! }.not_to change(ActiveStorage::Blob, :count)

    expect(family[:ivan].reload.avatar.blob).to eq blobs.first
    expect(family[:anna].reload.avatar.blob).to eq blobs.last
    expect(MergedPerson.find_by!(original_person_id: family[:ivan_b].id).avatar.blob).to eq blobs.second
  end

  it 'keeps both albums when the people had imported the same Facebook album' do
    facebook_url = 'https://www.facebook.com/media/set/?set=a.1000000000000202'
    album = FactoryBot.create(:album, person: family[:ivan], facebook_url:)
    other_album = FactoryBot.create(:album, person: family[:ivan_b], facebook_url:)
    photo = FactoryBot.create(:photo, album: other_album)

    MergeCoupleRequest::Merger.new(request).merge!

    expect(family[:ivan].reload.albums).to contain_exactly(album, other_album)
    expect(album.reload.facebook_url).to eq(facebook_url)
    expect(photo.reload.album).to eq(other_album)
  end

  it 'keeps both photos when the people had imported the same Facebook photo' do
    photo = FactoryBot.create(:photo, person: family[:ivan], facebook_photo_id: '1000000000000101')
    other_photo = FactoryBot.create(:photo, person: family[:ivan_b], facebook_photo_id: photo.facebook_photo_id)

    MergeCoupleRequest::Merger.new(request).merge!

    expect(family[:ivan].reload.photos).to contain_exactly(photo, other_photo)
    expect(photo.reload.facebook_photo_id).to eq('1000000000000101')
  end

  it 'refuses to apply a merge twice' do
    MergeCoupleRequest::Merger.new(request).merge!

    expect { MergeCoupleRequest::Merger.new(request).merge! }
      .to raise_error(MergeCoupleRequest::Merger::Error, 'This merge has already been applied.')
  end

  it 'changes nothing when a step of the merge fails' do
    sister = FactoryBot.create(:person, first_name: 'Vera', gender: 'female')
    Couple.create!(man: family[:ivan], woman: sister)
    Couple.create!(man: family[:ivan_b], woman: sister)

    expect { MergeCoupleRequest::Merger.new(request).merge! }.to raise_error(ActiveRecord::RecordNotUnique)

    expect(Couple.exists?(family[:couple_b].id)).to be true
    expect(Person.exists?(family[:ivan_b].id)).to be true
    expect(MergedPerson.count).to eq 0
    expect(request.reload).to be_draft
  end

  it 'only pairs people from their own couples' do
    stranger = FactoryBot.create(:person, first_name: 'Boris')

    item = request.merge_ambiguous_items.create(person_a: family[:petr], person_b: stranger)

    expect(item.errors[:person_b]).to include 'is not in couple B.'
  end

  it 'pairs a person only once per merge' do
    request.merge_ambiguous_items.create!(person_a: family[:petr], person_b: family[:petr_b])

    item = request.merge_ambiguous_items.create(person_a: family[:petr], person_b: family[:olga])

    expect(item.errors[:person_a_id]).to include 'has already been taken'
  end
end
