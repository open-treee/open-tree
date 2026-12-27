# frozen_string_literal: true

class ChangeCoupleTab < ActiveRecord::Migration[7.1]
  def up
    enable_extension 'uuid-ossp'
    add_column :couples, :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_index :couples, :uuid, unique: true
  end

  def down
    remove_index :couples, :uuid
    remove_column :couples, :uuid, :uuid
    execute "DROP EXTENSION IF EXISTS \"uuid-ossp\";"
  end
end
