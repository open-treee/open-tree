# frozen_string_literal: true

class AddContactsToPeople < ActiveRecord::Migration[7.1]
  def change
    change_table :people, bulk: true do |t|
      t.string :phone
      t.string :instagram_url
      t.string :telegram_url
    end
  end
end
