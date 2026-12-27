# frozen_string_literal: true

module Api
  # The JSON API of the front-end, the iPhone app and the browser extensions: an admin signs in
  # first, and errors come back as { error: } with the matching status. A controller's own
  # rescue_from wins over these, for a friendlier message.
  class BaseController < ApplicationController
    # Before the CSRF check, so a signed-out client hears "sign in", not "refresh".
    prepend_before_action :require_admin_user!

    rescue_from ActionController::InvalidAuthenticityToken do
      render json: { error: 'Refresh the page and try again.' }, status: :unprocessable_entity
    end
    rescue_from ActiveRecord::RecordNotFound do |error|
      render json: { error: "#{error.model || 'Record'} not found." }, status: :not_found
    end
    rescue_from ActiveRecord::RecordInvalid do |error|
      render json: { error: error.record.errors.full_messages.to_sentence }, status: :unprocessable_entity
    end

    private

    def require_admin_user!
      render json: { error: 'Sign in as an admin.' }, status: :unauthorized unless current_admin_user
    end
  end
end
