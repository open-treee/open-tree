# frozen_string_literal: true

module Api
  class SessionsController < BaseController
    skip_before_action :verify_authenticity_token, only: %i[create destroy]
    skip_before_action :require_admin_user!, except: :show

    def show
      no_store
      response.set_header('X-CSRF-Token', form_authenticity_token)
      render json: admin_user_json(current_admin_user)
    end

    def create
      admin_user = AdminUser.find_for_authentication(email: params[:email].to_s)
      if admin_user&.valid_password?(params[:password].to_s) && admin_user.active_for_authentication?
        start_session(admin_user)
        render json: admin_user_json(admin_user)
      else
        render json: { error: 'Invalid email or password.' }, status: :unauthorized
      end
    end

    def destroy
      sign_out(:admin_user)
      head :no_content
    end

    private

    def start_session(admin_user)
      # The iPhone app asks to stay signed in after it is closed (a two-week remember cookie).
      admin_user.remember_me = ActiveModel::Type::Boolean.new.cast(params[:remember_me])
      sign_in(:admin_user, admin_user)
      # Signing in starts a new session, so the token from GET /api/session no longer works.
      response.set_header('X-CSRF-Token', form_authenticity_token)
    end

    def admin_user_json(admin_user)
      { id: admin_user.id, name: admin_user.display_name }
    end
  end
end
