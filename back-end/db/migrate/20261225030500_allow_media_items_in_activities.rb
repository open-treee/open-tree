# frozen_string_literal: true

class AllowMediaItemsInActivities < ActiveRecord::Migration[7.1]
  NAME = 'activities_subject_type_check'
  OLD_TYPES = "subject_type IN ('Person', 'Couple', 'Photo', 'PhotoComment')"
  NEW_TYPES = "subject_type IN ('Person', 'Couple', 'Photo', 'PhotoComment', 'MediaItem')"

  def up
    replace_check(NEW_TYPES)
  end

  def down
    replace_check(OLD_TYPES)
  end

  private

  def replace_check(types)
    remove_check_constraint :activities, name: NAME
    add_check_constraint :activities, types, name: NAME
  end
end
