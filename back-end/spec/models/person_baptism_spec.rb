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
end
