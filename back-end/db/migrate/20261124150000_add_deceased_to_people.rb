# frozen_string_literal: true

class AddDeceasedToPeople < ActiveRecord::Migration[7.1]
  def change
    add_column :people, :deceased, :boolean, default: false, null: false
  end
end
