# frozen_string_literal: true

module Api
  class AdminUsersController < BaseController
    def index
      render json: AdminUser.order(:id).map { |admin_user| { id: admin_user.id, name: admin_user.display_name } }
    end
  end
end
