# frozen_string_literal: true

class ApplicationController < ActionController::Base
  before_action { Current.admin_user = current_admin_user }
end
