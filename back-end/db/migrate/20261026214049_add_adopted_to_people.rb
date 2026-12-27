# frozen_string_literal: true

class AddAdoptedToPeople < ActiveRecord::Migration[7.1]
  def change
    add_column :people, :adopted, :boolean, default: false, null: false
  end
end
