# frozen_string_literal: true

module ChromeExtension
  class Session
    TOKEN_PURPOSE = 'chrome_extension'
    TOKEN_LIFETIME = 12.hours
    TOKEN_DATA_SIZE = 2

    Result = Data.define(:admin_user, :token)

    def self.create(email:, password:)
      admin_user = AdminUser.find_for_authentication(email:)
      return unless admin_user&.valid_password?(password) && admin_user.active_for_authentication?

      token = verifier.generate([admin_user.id, admin_user.updated_at.to_i],
                                purpose: TOKEN_PURPOSE, expires_in: TOKEN_LIFETIME)
      Result.new(admin_user, token)
    end

    def self.admin_user(token)
      token_data = verifier.verified(token, purpose: TOKEN_PURPOSE)
      return unless token_data.is_a?(Array) && token_data.size == TOKEN_DATA_SIZE

      admin_user = AdminUser.find_by(id: token_data.first)
      admin_user if admin_user&.updated_at&.to_i == token_data.last
    end

    def self.verifier
      Rails.application.message_verifier(TOKEN_PURPOSE)
    end
    private_class_method :verifier
  end
end
