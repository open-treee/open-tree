# frozen_string_literal: true

module AdminAuthorship
  extend ActiveSupport::Concern

  included do
    belongs_to :created_by, class_name: 'AdminUser', optional: true
    belongs_to :edited_by, class_name: 'AdminUser', optional: true

    before_create { self.created_by ||= Current.admin_user }
    before_update if: -> { Current.admin_user && has_changes_to_save? && !edited_by_id_changed? } do
      self.edited_by = Current.admin_user
    end
  end
end
