# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ActiveAdmin couple merges' do
  include Devise::Test::IntegrationHelpers

  let(:couple_a) { couple_with_child('Ivan', 'Anna', 'Petr') }
  let(:couple_b) { couple_with_child('Ivan', 'Anna', 'Petr') }

  before { sign_in FactoryBot.create(:admin_user), scope: :admin_user }

  def couple_with_child(man_name, woman_name, child_name)
    man = FactoryBot.create(:person, first_name: man_name, gender: 'male')
    woman = FactoryBot.create(:person, first_name: woman_name, gender: 'female')
    FactoryBot.create(:person, first_name: child_name, father: man, mother: woman)
    Couple.find_by!(man:, woman:)
  end

  it 'merges a duplicate couple from the couple page through choices, pairing and apply' do
    get couple_path(couple_a)
    expect(response.body).to include 'Merge a duplicate'

    post merge_couple_requests_path,
         params: { merge_couple_request: { couple_a_id: couple_a.id, couple_b_id: couple_b.id } }
    merge = MergeCoupleRequest.last
    expect(response).to redirect_to edit_merge_couple_request_path(merge)

    post pair_children_merge_couple_request_path(merge),
         params: { person_a_id: couple_a.children.first.id, person_b_id: couple_b.children.first.id }
    get edit_merge_couple_request_path(merge)
    expect(response.body).to include 'Child: Petr (A) and Petr (B)'

    patch merge_couple_request_path(merge), params: { merge_couple_request: { choices: { start_date: 'b' } } }
    expect(merge.reload.choices).to eq('start_date' => 'b')

    delete apply_merge_couple_request_path(merge)
    follow_redirect!
    expect(response.body).to include 'Couple B was merged into couple A.'
    expect(Couple.exists?(couple_b.id)).to be false
    expect(MergedPerson.count).to eq 3
  end

  it 'lists merges with both partners of couple A, even after couple A is gone' do
    MergeCoupleRequest.create!(couple_a:, couple_b:)
    gone = couple_with_child('Oleg', 'Olga', 'Ira')
    MergeCoupleRequest.create!(couple_a: gone, couple_b:)
    gone.delete

    get merge_couple_requests_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(person_path(couple_a.man), person_path(couple_a.woman))
  end

  it 'does not change an applied merge' do
    merge = MergeCoupleRequest.create!(couple_a:, couple_b:)
    MergeCoupleRequest::Merger.new(merge).merge!

    patch merge_couple_request_path(merge), params: { merge_couple_request: { choices: { start_date: 'b' } } }

    expect(merge.reload.choices).to eq({})
  end

  it 'refuses an unknown choice' do
    merge = MergeCoupleRequest.create!(couple_a:, couple_b:)

    patch merge_couple_request_path(merge), params: { merge_couple_request: { choices: { start_date: 'c' } } }

    expect(response.body).to include 'has unknown entries: start_date'
    expect(merge.reload.choices).to eq({})
  end

  it 'lets an admin review and delete an archived person' do
    MergeCoupleRequest::Merger.new(MergeCoupleRequest.create!(couple_a:, couple_b:)).merge!
    merged = MergedPerson.first

    get merged_person_path(merged)
    expect(response.body).to include merged.display_name

    expect { delete merged_person_path(merged) }.to change(MergedPerson, :count).by(-1)
  end
end
