# frozen_string_literal: true

class AddDeletedAtToCouplePeople < ActiveRecord::Migration[7.1]
  def change
    change_table :couples, bulk: true do |table|
      table.datetime :man_deleted_at
      table.datetime :woman_deleted_at
    end
  end
end
