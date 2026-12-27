# frozen_string_literal: true

class AddFacebookUrlsToPeople < ActiveRecord::Migration[7.1]
  def change
    add_column :people, :facebook_urls, :json, default: [], null: false
  end
end
