# frozen_string_literal: true

class AllowGodparentLinksInActivities < ActiveRecord::Migration[7.1]
  NAME = 'activities_subject_type_check'
  OLD_TYPES = "subject_type IN ('Person', 'Couple', 'Photo', 'PhotoComment', 'MediaItem', 'Document', 'DocumentGroup')"
  NEW_TYPES = "subject_type IN ('Person', 'Couple', 'Photo', 'PhotoComment', 'MediaItem', 'Document', 'DocumentGroup', 'GodparentLink')"

  def change
    remove_check_constraint :activities, OLD_TYPES, name: NAME
    add_check_constraint :activities, NEW_TYPES, name: NAME
  end
end
