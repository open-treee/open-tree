# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person do
  let(:child) { FactoryBot.create(:person, first_name: 'Mila') }
  let(:godparent) { FactoryBot.create(:person, first_name: 'Oleg', last_name: 'Morozov') }

  it 'replaces the godparent list' do
    child.replace_godparents!([{ person_id: godparent.uuid }, { name: 'Aunt Olga' }])
    child.replace_godparents!([{ name: 'Uncle Ivan' }])

    expect(child.godparents_for_api).to eq([{ id: nil, name: 'Uncle Ivan', deleted: false }])
  end

  it 'keeps unchanged godparent links when the same list is saved again' do
    child.replace_godparents!([{ person_id: godparent.uuid }, { name: 'Aunt Olga' }])
    link_ids = child.godparent_links.order(:id).pluck(:id)
    Activity.delete_all

    child.replace_godparents!([{ person_id: godparent.uuid }, { name: 'Aunt Olga' }])

    expect(child.godparent_links.order(:id).pluck(:id)).to eq link_ids
    expect(Activity.where(subject_type: 'GodparentLink')).to be_empty
  end
end
