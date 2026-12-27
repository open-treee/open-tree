# frozen_string_literal: true

# == Schema Information
#
# Table name: admin_users
#
#  id                     :integer          not null, primary key
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  first_name             :string
#  last_name              :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_admin_users_on_email                 (email) UNIQUE
#  index_admin_users_on_reset_password_token  (reset_password_token) UNIQUE
#
require 'rails_helper'

RSpec.describe AdminUser do
  describe 'reset_password_token uniqueness' do
    it 'rejects a token that is already taken' do
      FactoryBot.create(:admin_user, reset_password_token: 'token')
      duplicate = FactoryBot.build(:admin_user, email: 'other@example.com', reset_password_token: 'token')

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:reset_password_token]).to be_present
    end

    it 'allows several admins without a token' do
      FactoryBot.create(:admin_user)

      expect(FactoryBot.build(:admin_user, email: 'other@example.com')).to be_valid
    end
  end
end
