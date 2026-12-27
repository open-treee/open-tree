# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ActiveAdmin couples index performance' do
  let(:admin_user) { FactoryBot.create(:admin_user) }

  def queries_during
    count = 0
    subscriber = ActiveSupport::Notifications.subscribe('sql.active_record') do |*, payload|
      count += 1 unless payload[:name].to_s.match?(/SCHEMA|TRANSACTION/)
    end
    yield
    count
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end

  before do
    sign_in admin_user, scope: :admin_user

    parent = nil
    200.times do
      man = FactoryBot.create(:person, gender: 'male', father: parent&.man, mother: parent&.woman)
      parent = FactoryBot.create(:couple, man:)
    end
  end

  describe 'GET /couples' do
    subject { get couples_path }

    it 'renders the index for a signed-in admin' do
      subject

      expect(response).to have_http_status(:ok)
    end

    it 'renders a page of couples within budget' do
      expect { subject }.to perform_under(200).ms.warmup(1).times.sample(5).times
    end

    it 'issues a handful of queries no matter how many couples exist' do
      subject

      # admin user, page, count, and one preload for each of the two people
      expect(queries_during { get couples_path }).to be <= 5
    end
  end
end
