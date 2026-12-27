# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SocialAccount do
  it 'recognises the network of a profile link and ignores other links' do
    links = ['https://m.facebook.com/profile.php?id=567', 'https://instagram.com/maria.gromova', 'https://m.ok.ru/profile/123456',
             'https://example.com/maria', nil]

    expect(links.map { |link| described_class.from_link(link)&.key })
      .to eq([%w[facebook 567], %w[instagram maria.gromova], %w[odnoklassniki 123456], nil, nil])
  end
end
