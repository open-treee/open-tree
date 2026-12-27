# frozen_string_literal: true

class ChangePeopleInstagramUrlToInstagramUrls < ActiveRecord::Migration[7.1]
  def up
    add_column :people, :instagram_urls, :json, default: [], null: false
    execute <<~SQL.squish
      UPDATE people SET instagram_urls = json_array(trim(instagram_url))
      WHERE instagram_url IS NOT NULL AND trim(instagram_url) != ''
    SQL
    execute 'ALTER TABLE people DROP COLUMN instagram_url'
  end

  def down
    add_column :people, :instagram_url, :string
    execute "UPDATE people SET instagram_url = json_extract(instagram_urls, '$[0]')"
    execute 'ALTER TABLE people DROP COLUMN instagram_urls'
  end
end
