# frozen_string_literal: true

class AddOdnoklassnikiUrlsToPeople < ActiveRecord::Migration[7.1]
  def change
    add_column :people, :odnoklassniki_urls, :json, default: [], null: false
  end
end
